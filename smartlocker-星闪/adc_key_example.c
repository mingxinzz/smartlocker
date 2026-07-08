#include "adc.h"
#include "adc_porting.h"
#include "cmsis_os2.h"
#include "common_def.h"
#include "ohos_init.h"
#include "soc_osal.h"
#include "stdio.h"
#include <stdio.h>
#include "iot_pwm.h"
#include "charging_pile.h"
#include "iot_gpio.h"
#include "iot_gpio_ex.h"

#define ADC_CHANNEL 2 // 要读取的 ADC 通道

#define PWM_GPIO IOT_IO_NAME_GPIO_11
#define PWM_GPIO_FUNC IOT_IO_FUNC_GPIO_11_PWM3_OUT
#define PWM_PORT 3
#define FREQUENCY 2000

int pwm_time = 0;

/***************************************************************
 * 函数名称: pwm_beep
 * 说    明: 蜂鸣器触发，num * 100ms
 ***************************************************************/
int pwm_beep(int num)
{
    pwm_time = num * 100;
    return 0;
}

/***************************************************************
 * 函数名称: pwm_beep_main
 * 说    明: 蜂鸣器 PWM 线程
 ***************************************************************/
void pwm_beep_main(void *arg)
{
    (void)arg;
    IoTGpioInit(PWM_GPIO);
    (void)IoSetFunc(PWM_GPIO, PWM_GPIO_FUNC);

    if (IoTPwmInit(PWM_PORT) != 0) {
        printf("[PWM] IoTPwmInit failed!\n");
        return;
    }

    printf("[PWM] buzzer ready.\n");

    for (;;) {
        if (pwm_time > 0) {
            if (pwm_time-- == 0) {
                IoTPwmStart(PWM_PORT, 0, FREQUENCY);
            } else {
                IoTPwmStart(PWM_PORT, 50, FREQUENCY);
            }
        }
        osDelay(1);
    }
}

/***************************************************************
 * 函数名称: adc_init
 * 说    明: ADC 初始化
 ***************************************************************/
int adc_init(void)
{
    printf("[ADC] Initializing ADC...\r\n");
    int ret = uapi_adc_init(ADC_CLOCK_NONE);
    if (ret != 0) {
        printf("[ADC] Failed to initialize ADC! Error code: %d\r\n", ret);
    } else {
        printf("[ADC] ADC initialized successfully.\r\n");
    }
    return ret;
}

int adc_key = 0;

/***************************************************************
 * 函数名称: adc_read_channel
 * 说    明: ADC 按键 + 外卖柜业务逻辑
 *        K1 = 存件  K2 = 取件完成  K3 = 复位清空
 ***************************************************************/
int adc_read_channel(uint16_t *voltage_mV)
{
    int ret = adc_port_read(ADC_CHANNEL, voltage_mV);
    if (ret != 0) {
        printf("[ADC] Read failed on channel %d, error code: %d\r\n", ADC_CHANNEL, ret);
    }

    if (*voltage_mV >= 2500 && *voltage_mV <= 2900) {
        adc_key = 1;
        // printf("Mid Key!\r\n");
    } else if (*voltage_mV >= 2000 && *voltage_mV <= 2300) {
        adc_key = 2;
        // printf("UP Key!\r\n");
    } else if (*voltage_mV >= 1500 && *voltage_mV <= 1800) {
        adc_key = 3;
        // printf("Down Key!\r\n");
    } else if (*voltage_mV >= 0 && *voltage_mV <= 200) {
        adc_key = 4;

        /* ===== K1: 存件 ===== */
        if (strcmp(g_order_status, "deposited") != 0) {
            strncpy(g_order_status, "deposited", sizeof(g_order_status) - 1);
            if (g_order_id[0] == '\0') {
                sprintf(g_order_id, "ORD%03d",
                        (int)(osKernelGetTickCount() / 100));
            }
            printf("[LOCKER] K1: Deposit, order=%s\n", g_order_id);
        }
        // printf("K1 Key!\r\n");
    } else if (*voltage_mV >= 400 && *voltage_mV <= 700) {
        adc_key = 5;

        /* ===== K2: 取件完成 ===== */
        if (strcmp(g_order_status, "picked_up") != 0) {
            strncpy(g_order_status, "picked_up", sizeof(g_order_status) - 1);
            printf("[LOCKER] K2: Pickup, order=%s done\n", g_order_id);
            memset(g_order_id, 0, sizeof(g_order_id));
        }
        // printf("K2 Key!\r\n");
    } else if (*voltage_mV >= 850 && *voltage_mV <= 1150) {
        adc_key = 6;

        /* ===== K3: 复位清空 ===== */
        strncpy(g_order_status, "idle", sizeof(g_order_status) - 1);
        memset(g_order_id, 0, sizeof(g_order_id));
        printf("[LOCKER] K3: Reset to idle\n");
        // printf("K3 Key!\r\n");
    }
    return ret;
}

/***************************************************************
 * 函数名称: adc_key_main
 * 说    明: ADC 按键读取循环
 ***************************************************************/
void adc_key_main(void *arg)
{
    (void)arg;
    uint16_t voltage = 0;
    adc_init();
    for (;;) {
        adc_read_channel(&voltage);
        osDelay(10);
    }
}

/***************************************************************
 * 函数名称: adc_key_example
 * 说    明: 系统注册
 ***************************************************************/
static void adc_key_example(void)
{
    osThreadAttr_t attr = {0};
    attr.name = "adc_key_main";
    attr.stack_size = 4096;
    attr.priority = osPriorityNormal;

    if (osThreadNew(adc_key_main, NULL, &attr) == NULL) {
        printf("[ADCKeyTest] Failed to create adc_key_main thread!\n");
    }
    attr.name = "pwm_beep_main";
    if (osThreadNew(pwm_beep_main, NULL, &attr) == NULL) {
        printf("[ADCKeyTest] Failed to create pwm_beep_main thread!\n");
    }
}

APP_FEATURE_INIT(adc_key_example);
