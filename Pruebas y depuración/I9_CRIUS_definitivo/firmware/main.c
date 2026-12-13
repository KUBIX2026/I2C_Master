#include <femtorv32.h>
#include "peripheral_registers.h"
#define MB ((volatile uint32_t*)0x00490000u)
#define TR ((volatile uint32_t*)0x004a0000u)
#define UD (*(volatile uint32_t*)0x00400008u)
#define UC (*(volatile uint32_t*)0x00400010u)
#define BUSY 0x200u
#define LIMIT 100000u
static unsigned uart_error;
static uint32_t ticks(void){uint32_t t; __asm__ volatile("rdcycle %0":"=r"(t));return t;}
static void wait_ticks(uint32_t n){uint32_t t=ticks();while((uint32_t)(ticks()-t)<n){}}
static void put(char c){unsigned i; if(uart_error)return;
 for(i=0;i<LIMIT&&(UC&BUSY);i++){} if(i==LIMIT){uart_error=1;return;}
 UD=(uint8_t)c;UC=1;for(i=0;i<LIMIT&&!(UC&BUSY);i++){} UC=0;if(i==LIMIT)uart_error=1;
}
static void text(const char*s){while(*s)put(*s++);}
static void hex(uint32_t x){static const char h[]="0123456789ABCDEF";put(h[(x>>4)&15]);put(h[x&15]);}
static void report(uint32_t op,uint32_t a,int rc){uint32_t s=TR[0],n=s&63u;
 put(op==1?'W':'R');put(' ');hex(a>>8);hex(a);put(' ');
 if(n>32)n=32;
 for(uint32_t i=0;i<n;i++){uint32_t e=TR[i+1];if(e==1)text("START ");else if(e==2)text("Sr ");else if(e==3)text("STOP ");else if(e&0x1000){hex(e>>1);text(e&1?":N ":":A ");}else text("? ");}
 if(s&256){text("OVERFLOW ");}
 text("RC=");hex((uint32_t)rc);text("\r\n");
}
#define CHECK(e) do{rc=(e);if(rc)goto end;}while(0)
static int transfer(uint32_t op,uint32_t a,uint8_t *v){int rc;
 TR[0]=1;
 if(a>=32768 || (op!=1&&op!=2))return -3;
 CHECK(hw_i2c_init());CHECK(hw_i2c_start(0x50,0));CHECK(hw_i2c_write_byte((uint8_t)(a>>8)));CHECK(hw_i2c_write_byte((uint8_t)a));
 if(op==1){CHECK(hw_i2c_write_byte(*v));CHECK(hw_i2c_stop());wait_ticks(250000u);}
 else {CHECK(hw_i2c_start(0x50,1));CHECK(hw_i2c_read_byte(v,1));}
 end:
 if(rc)hw_i2c_reset();
 wait_ticks(2000u);
 return rc;
}
int main(void){UC=0;wait_ticks(250000u);text("I9 READY\r\n");MB[0]=1;
 for(;;){if(MB[0]!=2)continue;uint32_t cmd=MB[2],op=cmd>>16,a=cmd&65535u;uint8_t v=(uint8_t)MB[3];uart_error=0;
 int rc=transfer(op,a,&v);report(op,a,rc);
 if((TR[0]&256u)||uart_error){if(!rc)rc=-7;}
 MB[4]=((uint32_t)(uint8_t)rc<<8)|v;MB[0]=3;
 }
}
