#include "include/i2_eeprom.h"

/* Reservado exclusivamente al banco de pruebas; no usar en la consola. */
#define RESULT ((volatile uint32_t *)(uintptr_t)0x00000E00u)
_Static_assert(I2C_CTRL == 0x00450000u, "CTRL");
_Static_assert(I2C_STATUS == 0x00450004u, "STATUS");
_Static_assert(I2C_DATA == 0x00450008u, "DATA");
_Static_assert(I2C_PRESCALER == 0x0045000Cu, "PRESCALER");

static void check(unsigned step, int rc, int expected)
{
    RESULT[1] = step;
    RESULT[2] = (uint32_t)rc;
    if (rc != expected) {
        RESULT[0] = 0xBAD00000u | step;
        for (;;) __asm__ volatile ("nop");
    }
}

void test_main(void)
{
    uint8_t device = 0, data = 0;
    uint8_t out[2] = {0, 0};
    const uint8_t in[2] = {0x48, 0x4F};
    RESULT[0] = 0x49324300u;
    check(1, i2c_init(27000000u), HW_I2C_OK);
    RESULT[3] = KUBIX_I2C_REG_PRESCALER;
    check(2, RESULT[3] == 269u ? 0 : -10, 0);
    check(3, eeprom_detect(&device), HW_I2C_OK);
    RESULT[4] = device;
    check(4, device == 0x50u ? 0 : -10, 0);
    check(5, eeprom_probe(), HW_I2C_OK);
    check(6, eeprom_write(0x0123u, 0xA5u), HW_I2C_OK);
    check(7, eeprom_read(0x0123u, &data), HW_I2C_OK);
    RESULT[5] = data;
    check(8, data == 0xA5u ? 0 : -10, 0);
    check(9, eeprom_write(0x0123u, 0x5Au), HW_I2C_OK);
    check(10, eeprom_read(0x0123u, &data), HW_I2C_OK);
    RESULT[6] = data;
    check(11, data == 0x5Au ? 0 : -10, 0);
    check(12, eeprom_write_block(0x023Fu, in, 2), HW_I2C_OK);
    check(13, eeprom_read_block(0x023Fu, out, 2), HW_I2C_OK);
    RESULT[7] = ((uint32_t)out[0] << 8) | out[1];
    check(14, out[0] == in[0] && out[1] == in[1] ? 0 : -10, 0);
    /* Esclavo ausente, NACK y STOP automatico. */
    check(15, eeprom_write_at(0x57u, 0x0100u, 0xAAu), HW_I2C_NACK);
    RESULT[8] = kubix_hw_i2c_read_status();
    check(16, RESULT[8] == 0x0Du ? 0 : -10, 0);
    check(17, eeprom_read(0x8000u, &data), HW_I2C_ARG);
    check(18, eeprom_probe(), HW_I2C_OK);
    RESULT[9] = kubix_hw_i2c_read_status();
    check(19, RESULT[9] == 0x05u ? 0 : -10, 0);
    RESULT[0] = 0x600D600Du;
    for (;;) __asm__ volatile ("nop");
}
