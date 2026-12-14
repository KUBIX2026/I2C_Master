#include "i2c_eeprom.h"

/* Llamar explícitamente desde el ejemplo del SoC; escribe 0x0200–0x0203. */
int i2c_eeprom_prueba(uint32_t clk_hz)
{
    static const uint8_t esperado[] = { 'H', 'O', 'L', 'A' };
    uint8_t leidos[sizeof esperado];

    int result = i2c_init(clk_hz);
    if (result == HW_I2C_OK)
        result = eeprom_probe();
    if (result == HW_I2C_OK)
        result = eeprom_write_block(0x0200u, esperado, sizeof esperado);
    if (result == HW_I2C_OK)
        result = eeprom_read_block(0x0200u, leidos, sizeof leidos);
    if (result != HW_I2C_OK)
        return result;

    for (size_t n = 0; n < sizeof esperado; ++n)
        if (leidos[n] != esperado[n])
            return HW_I2C_STATE;
    return HW_I2C_OK;
}
