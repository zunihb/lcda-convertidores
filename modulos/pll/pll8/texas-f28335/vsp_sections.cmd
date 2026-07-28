/*
 * Supplemental sections for the two paper-derived VSP candidates.
 * The standard C2000Ware 28335_RAM_lnk.cmd remains the primary linker file.
 */
SECTIONS
{
    VSP_CODE : > RAML3, PAGE = 0
    PLL_FROZEN_CODE : > RAML3, PAGE = 0
}
