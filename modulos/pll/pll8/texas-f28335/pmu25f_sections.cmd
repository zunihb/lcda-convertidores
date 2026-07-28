/* Frozen PMU 25F PCHIP coefficients.  The executable remains RAM based. */
MEMORY
{
PAGE 0:
    PMUFLASH : origin = 0x300000, length = 0x008000
}

SECTIONS
{
    PMU_COEFFS : > PMUFLASH, PAGE = 0
    /* Online transient accumulators are an instrumented replay pass.  Keep
       PLL hot paths in RAM and place only the measurement code in Flash. */
    TRANSIENT_CODE : > PMUFLASH, PAGE = 0
    /* Hot replay/evaluator code in RAM; the frozen coefficients stay Flash. */
    PMU_CODE   : > RAML3, PAGE = 0
    /* External comparable q accumulator, isolated from J_SYNC state. */
    COMMON_VQ_DATA : > RAML5, PAGE = 1
    TRANSIENT_DATA : > RAML5, PAGE = 1
    V2_RING_DATA : > RAML6, PAGE = 1
}
