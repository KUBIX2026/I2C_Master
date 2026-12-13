#include "i2c_eeprom.h"
#include "i2c_regs.h"

#ifndef TEST_CLK_HZ
#define TEST_CLK_HZ 25000000u
#endif

extern volatile uint32_t RESULT[2];
#define MMIO(offset) (*(volatile uint32_t *)(uintptr_t)(I2C_BASE + (offset)))

#define CHECK(condition) do { if (!(condition)) return fail(__LINE__); } while (0)

static int fail(uint32_t line)
{
    RESULT[0] = 0xbad00000u | line;
    return 1;
}

int main(void)
{
    static const uint8_t texto[] = { 'H', 'O', 'L', 'A' };
    uint8_t leidos[sizeof texto] = {0};

    CHECK(i2c_init(0u) == HW_I2C_ARG);
    CHECK(i2c_init(TEST_CLK_HZ) == HW_I2C_OK);
    CHECK(MMIO(0x0cu) == TEST_CLK_HZ / 100000u - 1u);
    CHECK(MMIO(0x10cu) == 0u);
    (*(volatile uint8_t *)(uintptr_t)(I2C_BASE + I2C_PRESCALER)) = 0;
    CHECK(MMIO(I2C_PRESCALER) == TEST_CLK_HZ / 100000u - 1u);
    MMIO(I2C_STATUS) = 0xffffffffu;
    CHECK(MMIO(I2C_STATUS) == I2C_STATUS_READY);

    CHECK(eeprom_probe() == HW_I2C_NACK);
    RESULT[1] = 1u;
    while (RESULT[1] != 2u) {}
    CHECK(eeprom_probe() == HW_I2C_OK);

    CHECK(eeprom_write_block(0x7fffu, texto, sizeof texto) == HW_I2C_ARG);
    CHECK(eeprom_read_block(0x8000u, leidos, 1u) == HW_I2C_ARG);
    CHECK(eeprom_read(0x0200u, NULL) == HW_I2C_ARG);
    CHECK(eeprom_write_block(0x0200u, NULL, 0u) == HW_I2C_OK);
    CHECK(eeprom_write_block(0x023fu, texto, sizeof texto) == HW_I2C_OK);
    CHECK(eeprom_read_block(0x023fu, leidos, sizeof leidos) == HW_I2C_OK);
    for (size_t n = 0; n < sizeof texto; ++n)
        CHECK(leidos[n] == texto[n]);
    CHECK(eeprom_read(0x7fffu, &leidos[0]) == HW_I2C_OK && leidos[0] == 0xffu);

    RESULT[0] = 0x600dc0deu;
    return 0;
}
