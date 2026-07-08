#ifndef TM1650_H_
#define TM1650_H_

#include <stdint.h>
#include "iot_gpio_ex.h" // 鸿蒙GPIO扩展API
#include "cmsis_os2.h"   // 任务锁依赖

// -------------------------- 亮度控制参数（与原驱动一致）--------------------------
#define TM1650_BRIGHT1       0x11   /* 一级亮度，打开LED显示 */
#define TM1650_BRIGHT2       0x21   /* 二级亮度，打开LED显示 */
#define TM1650_BRIGHT3       0x31   /* 三级亮度，打开LED显示 */
#define TM1650_BRIGHT4       0x41   /* 四级亮度，打开LED显示 */
#define TM1650_BRIGHT5       0x51   /* 五级亮度，打开LED显示 */
#define TM1650_BRIGHT6       0x61   /* 六级亮度，打开LED显示 */
#define TM1650_BRIGHT7       0x71   /* 七级亮度，打开LED显示 */
#define TM1650_BRIGHT8       0x01   /* 八级亮度，打开LED显示 */
#define TM1650_DSP_OFF       0x00   /* 关闭LED显示 */

// -------------------------- 数码管位选（与原驱动一致）--------------------------
#define TM1650_DIG1     0  /* 第1位（最左） */
#define TM1650_DIG2     1  /* 第2位 */
#define TM1650_DIG3     2  /* 第3位 */
#define TM1650_DIG4     3  /* 第4位（最右） */

// -------------------------- 小数点控制（与原驱动一致）--------------------------
#define ENABLE      1  /* 开启小数点 */
#define DISABLE     0  /* 关闭小数点 */

// -------------------------- 软件IIC引脚定义（适配鸿蒙+WS63）--------------------------
#define TM1650_SCL_PIN    IOT_IO_NAME_GPIO_0  /* SCL → IO00 */
#define TM1650_SDA_PIN    IOT_IO_NAME_GPIO_10 /* SDA → IO10 */
#define TM1650_SLAVE_ADDR 0x48                /* TM1650 IIC从机地址（固定0x48） */

// -------------------------- 对外接口（与原驱动一致）--------------------------
void TM1650_init(void);
void TM1650_bright(uint8_t param);          // 设置亮度
void TM1650_showNum(int num);               // 显示4位以内数字（右对齐，前补0）
void TM1650_clear(void);                    // 清空显示
void TM1650_print(uint8_t dig, uint8_t seg_data); // 指定位置显示数字（无小数点）
void TM1650_pointPrint(uint8_t dig, uint8_t seg_data, uint8_t point); // 带小数点显示
void TM1650_addPrint(uint8_t dig, uint8_t seg_data); // 直接写入段码（阴码）
void TM1650_lambLineTest(uint8_t dig);      // 灯段测试

#endif // TM1650_H_