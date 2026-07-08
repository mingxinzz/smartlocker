#include "cmsis_os2.h"
#include "iot_errno.h"
#include "iot_gpio.h"
#include "iot_gpio_ex.h"
#include "iot_i2c.h"
#include "ohos_init.h"
#include "oled.h"
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "charging_pile.h"

char plateNumber[20] = {"0"};
int nearlinkStatus = 0;

/***************************************************************
 * 函数名称: oled_i2c_main
 * 说    明: 外卖柜 OLED 显示任务
 * 参    数: 无
 * 返 回 值: 无
 ***************************************************************/
void oled_i2c_main(void *arg)
{
    IoTGpioInit(1);
    IoSetFunc(IOT_IO_NAME_GPIO_15, IOT_IO_FUNC_GPIO_15_I2C1_SDA);
    IoSetFunc(IOT_IO_NAME_GPIO_16, IOT_IO_FUNC_GPIO_16_I2C1_SCL);
    IoTI2cInit(1, 400000);
    OLED_Init();
    OLED_ColorTurn(0);
    OLED_DisplayTurn(0);
    OLED_Clear();

    while (1) {
        OLED_Clear();

        // 第1行：格口编号
        char line1[30] = {0};
        sprintf(line1, "Compartment:%s", g_compartment_id);
        OLED_ShowString(8, 0, line1, 8, 1);

        // 第2行：订单号 + 取餐码
        char line2[30] = {0};
        if (g_order_id[0] != '\0')
            sprintf(line2, "Ord:%s Code:%s", g_order_id, g_code);
        else
            sprintf(line2, "Ord:--- Code:%s", g_code);
        OLED_ShowString(8, 12, line2, 8, 1);

        // 第3行：订单状态
        char line3[30] = {0};
        sprintf(line3, "Status:%s", g_order_status);
        OLED_ShowString(8, 24, line3, 8, 1);

        // 第4行：门状态 + 是否有物
        char line4[30] = {0};
        float dist_cm = 0.0f;
        sscanf(distanceData, "%f", &dist_cm);
        const char *occupied = (dist_cm > 0.0f && dist_cm < 30.0f) ? "Yes" : "No";
        const char *door;
        if (g_door_override[0] != '\0') {
            door = g_door_override;
        } else {
            door = (dist_cm > 0.0f && dist_cm < 30.0f) ? "close" : "open";
        }
        sprintf(line4, "Door:%s Occ:%s", door, occupied);
        OLED_ShowString(8, 36, line4, 8, 1);

        // 第5行：存放时长 + 温湿度
        char line5[30] = {0};
        int mins = pile_time / 60;
        int secs = pile_time % 60;
        sprintf(line5, "%dm%ds %sC %s%%", mins, secs,
                g_temperature, g_humidity);
        OLED_ShowString(8, 48, line5, 8, 1);

        OLED_Refresh();
        osDelay(100);
    }

    OLED_Refresh();
}

/***************************************************************
 * 函数名称: oled_i2c_example
 * 说    明: 系统注册函数
 * 参    数: 无
 * 返 回 值: 无
 ***************************************************************/
static void oled_i2c_example(void)
{
    osThreadAttr_t attr = {0};
    attr.name = "oled_i2c_main";
    attr.stack_size = 4096;
    attr.priority = osPriorityNormal;

    if (osThreadNew(oled_i2c_main, NULL, &attr) == NULL) {
        printf("[OledTest] Failed to create oled_i2c_main thread!\n");
    }
}

APP_FEATURE_INIT(oled_i2c_example);
