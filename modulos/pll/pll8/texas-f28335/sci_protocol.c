#include "sci_protocol.h"
#include "capture.h"
#include "profiling.h"

#define SCI_BRR_115200 40U
#define SCI_LINE_SIZE 32U

extern volatile Uint16 scenario_id;
extern volatile Uint16 pll_id;
extern volatile Uint32 sample_time_us;
extern volatile Uint32 delay_us;
extern volatile Uint16 run_enable;
extern volatile Uint16 run_reset;
extern volatile Uint16 pll_enabled;
extern volatile Uint16 trace_pending;
extern volatile Uint32 sample_index;
extern volatile float va;
extern volatile float vb;
extern volatile float vc;
extern volatile float theta_hat;
extern volatile float f_hat;
extern volatile float vq;
extern volatile Uint16 lock;
extern volatile float sample_time_applied_us;
extern volatile float sample_time_commanded_us;
extern volatile Uint32 vsp_timer_saturation_count;
extern volatile Uint32 vsp_timer_update_count;

static char line[SCI_LINE_SIZE];
static Uint16 line_pos = 0U;

static void putc_sci(char c)
{
    while (SciaRegs.SCIFFTX.bit.TXFFST >= 16U) { }
    SciaRegs.SCITXBUF = (Uint16)c;
}

static void puts_sci(const char *s)
{
    while (*s != '\0') putc_sci(*s++);
}

static void put_u32(Uint32 value)
{
    char b[11];
    Uint16 n = 0U;
    if (value == 0UL) { putc_sci('0'); return; }
    while (value > 0UL) { b[n++] = (char)('0' + (Uint16)(value % 10UL)); value /= 10UL; }
    while (n > 0U) putc_sci(b[--n]);
}

static void put_float(float value, Uint16 decimals)
{
    static const Uint32 p10[5] = {1UL, 10UL, 100UL, 1000UL, 10000UL};
    Uint32 scale;
    long scaled;
    Uint32 divisor;
    if (decimals > 4U) decimals = 4U;
    scale = p10[decimals];
    scaled = (long)(value * (float)scale + ((value >= 0.0f) ? 0.5f : -0.5f));
    if (scaled < 0L) { putc_sci('-'); scaled = -scaled; }
    put_u32((Uint32)scaled / scale);
    if (decimals > 0U) {
        putc_sci('.');
        for (divisor = scale / 10UL; divisor > 0UL; divisor /= 10UL)
            putc_sci((char)('0' + (Uint16)(((Uint32)scaled / divisor) % 10UL)));
    }
}

static Uint16 parse_u32(const char *s, Uint32 *value)
{
    Uint32 v = 0UL;
    Uint16 n = 0U;
    while (*s != '\0') {
        if ((*s < '0') || (*s > '9')) return 0U;
        v = v * 10UL + (Uint32)(*s - '0');
        n++;
        s++;
    }
    if (n == 0U) return 0U;
    *value = v;
    return 1U;
}

static void reply(Uint16 ok, const char *command)
{
    puts_sci(ok ? "#OK," : "#ERR,");
    puts_sci(command);
    puts_sci("\r\n");
}

static void apply_line(char *command)
{
    Uint32 value;
    Uint16 ok = 0U;
    char *arg = command + 2;
    if ((command[0] == 'Z') && (command[1] == '\0')) {
        run_reset = 1U;
        ok = 1U;
    } else if ((command[1] == ',') && parse_u32(arg, &value)) {
        switch (command[0]) {
            case 'C': if (value < 15UL) { scenario_id = (Uint16)value; run_reset = 1U; ok = 1U; } break;
            case 'P': if (value < (Uint32)PLL_ID_COUNT) { pll_id = (Uint16)value; run_reset = 1U; ok = 1U; } break;
            case 'T': if ((value >= 20UL) && (value <= 1500UL)) { sample_time_us = value; run_reset = 1U; ok = 1U; } break;
            case 'D': if (value <= 300UL) { delay_us = value; run_reset = 1U; ok = 1U; } break;
            case 'R': if (value <= 1UL) { run_enable = (Uint16)value; ok = 1U; } break;
            case 'E': if (value <= 1UL) { pll_enabled = (Uint16)value; run_reset = 1U; ok = 1U; } break;
            default: break;
        }
    }
    reply(ok, command);
}

void SCI_init(void)
{
    EALLOW;
    SysCtrlRegs.PCLKCR0.bit.SCIAENCLK = 1U;
    GpioCtrlRegs.GPAPUD.bit.GPIO28 = 0U;
    GpioCtrlRegs.GPAQSEL2.bit.GPIO28 = 3U;
    GpioCtrlRegs.GPAMUX2.bit.GPIO28 = 1U;
    GpioCtrlRegs.GPAPUD.bit.GPIO29 = 0U;
    GpioCtrlRegs.GPAMUX2.bit.GPIO29 = 1U;
    EDIS;
    SciaRegs.SCICCR.all = 0x0007U;
    SciaRegs.SCICTL1.all = 0x0003U;
    SciaRegs.SCICTL2.all = 0x0000U;
    SciaRegs.SCIHBAUD = 0U;
    SciaRegs.SCILBAUD = SCI_BRR_115200;
    SciaRegs.SCIFFTX.all = 0xE040U;
    SciaRegs.SCIFFRX.all = 0x2044U;
    SciaRegs.SCIFFCT.all = 0U;
    SciaRegs.SCICTL1.all = 0x0023U;
    puts_sci("#PLL_BENCH_READY\r\n");
}

void SCI_poll(void)
{
    while (SciaRegs.SCIFFRX.bit.RXFFST != 0U) {
        char c = (char)(SciaRegs.SCIRXBUF.all & 0x00FFU);
        if ((c == '\r') || (c == '\n')) {
            if (line_pos > 0U) { line[line_pos] = '\0'; apply_line(line); line_pos = 0U; }
        } else if (line_pos < SCI_LINE_SIZE - 1U) {
            line[line_pos++] = c;
        } else {
            line_pos = 0U;
        }
    }
}

void SCI_reportTrace(void)
{
    trace_pending = 0U;
    puts_sci("T,"); put_u32(sample_index);
    putc_sci(','); put_float(va, 4U); putc_sci(','); put_float(vb, 4U); putc_sci(','); put_float(vc, 4U);
    putc_sci(','); put_float(theta_hat, 4U); putc_sci(','); put_float(f_hat, 4U);
    putc_sci(','); put_float(vq, 4U); puts_sci("\r\n");
}

void SCI_reportSummary(void)
{
    puts_sci("SUMMARY,"); put_u32(scenario_id); putc_sci(','); put_u32(pll_id);
    putc_sci(','); put_u32(sample_time_us); putc_sci(','); put_u32(delay_us);
    putc_sci(','); put_float(metric_theta_rms_deg, 4U); putc_sci(','); put_float(metric_theta_max_deg, 4U);
    putc_sci(','); put_float(metric_frequency_rms_hz, 4U); putc_sci(','); put_float(metric_frequency_max_hz, 4U);
    putc_sci(','); put_float(metric_vq_rms, 4U); putc_sci(','); put_float(metric_recovery_ms, 3U);
    putc_sci(','); put_float(execution_time_us_mean, 3U); putc_sci(','); put_float(execution_time_us_max, 3U);
    putc_sci(','); put_float(execution_time_us_p99, 3U); putc_sci(','); put_u32(overrun_count);
    putc_sci(','); put_u32(isr_cycles_max); putc_sci(','); put_u32(isr_overrun_count);
    putc_sci(','); put_u32(metric_invalid_count); putc_sci(','); put_u32(metric_unlock_count);
    putc_sci(','); put_u32(metric_unlock_after_eval_count); putc_sci(','); put_u32(lock);
    putc_sci(','); put_u32(metric_phase_discontinuities); puts_sci("\r\n");
    if ((pll_id == (Uint16)PLL_ID_VSPF_SGT) ||
        (pll_id == (Uint16)PLL_ID_VSP_MSDFT)) {
        puts_sci("VSP_TS,"); put_u32(pll_id);
        putc_sci(','); put_float(metric_sample_time_min_us, 4U);
        putc_sci(','); put_float(metric_sample_time_mean_us, 4U);
        putc_sci(','); put_float(metric_sample_time_max_us, 4U);
        putc_sci(','); put_float(metric_sample_time_delta_max_us, 4U);
        putc_sci(','); put_float(sample_time_applied_us, 4U);
        putc_sci(','); put_float(sample_time_commanded_us, 4U);
        putc_sci(','); put_u32(vsp_timer_saturation_count);
        putc_sci(','); put_u32(vsp_timer_update_count); puts_sci("\r\n");
    }
}
