#ifndef SCI_PROTOCOL_H
#define SCI_PROTOCOL_H

#include "DSP2833x_Device.h"

void SCI_init(void);
void SCI_poll(void);
void SCI_reportSummary(void);
void SCI_reportTrace(void);

#endif
