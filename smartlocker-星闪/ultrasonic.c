#include "ultrasonic.h"
#include "cmsis_os2.h"
#include "iot_errno.h"
#include "iot_gpio.h"
#include "iot_gpio_ex.h"
#include "systick.h"  // 引入Systick驱动头文件
#include <math.h>
#include <stdio.h>

static uint32_t g_trig_io;
static uint32_t g_echo_io;

/**
 * @brief  超声波初始化（初始化GPIO + Systick定时器）
 * @param  trig_io: TRIG引脚（输出）
 * @param  echo_io: ECHO引脚（输入）
 * @retval 操作结果: IOT_SUCCESS=成功, IOT_FAILURE=失败
 */
uint32_t Ultrasonic_Init(uint32_t trig_io, uint32_t echo_io)
{
    g_trig_io = trig_io;
    g_echo_io = echo_io;

    // 初始化TRIG引脚（输出）
    IoTGpioInit(g_trig_io);
    IoSetFunc(g_trig_io, IOT_IO_FUNC_GPIO_14_GPIO);
    IoTGpioSetDir(g_trig_io, IOT_GPIO_DIR_OUT);
    IoTGpioSetOutputVal(g_trig_io, IOT_GPIO_VALUE0);

    // 初始化ECHO引脚（输入，上拉）
    IoTGpioInit(g_echo_io);
    IoSetFunc(g_echo_io, IOT_IO_FUNC_GPIO_3_GPIO);
    IoTGpioSetDir(g_echo_io, IOT_GPIO_DIR_IN);
    IoSetPull(g_echo_io, IOT_IO_PULL_UP);

    // 初始化Systick定时器（核心修改：替代软件延时）
    uapi_systick_init();
    printf("[Ultrasonic] Systick timing initialized. TRIG:%d, ECHO:%d\n", trig_io, echo_io);

    return IOT_SUCCESS;
}

/**
 * @brief  测量距离（Systick定时器计时版，精度更高、CPU占用更低）
 * @param  distance_cm: 用于存储测量结果的指针 (单位: 厘米)
 * @retval 操作结果, IOT_SUCCESS 表示成功
 */
uint32_t Ultrasonic_MeasureDistance(float *distance_cm)
{
    if (distance_cm == NULL)
        return IOT_FAILURE;

    *distance_cm = 0.0f;
    IotGpioValue level;
    uint64_t start_time_us = 0;
    uint64_t end_time_us = 0;
    uint64_t time_elapsed_us = 0;

    // --- 1. 发送TRIG触发信号（10~20us高电平，用Systick精准延时）---
    IoTGpioSetOutputVal(g_trig_io, IOT_GPIO_VALUE1);
    uapi_systick_delay_us(15);  // Systick微秒级延时（替代软件循环）
    IoTGpioSetOutputVal(g_trig_io, IOT_GPIO_VALUE0);

    // --- 2. 等待ECHO引脚变为高电平（带超时，Systick计时）---
    const uint32_t WAIT_HIGH_TIMEOUT_US = 100000;  // 100ms超时（无遮挡）
    start_time_us = uapi_systick_get_us();         // 记录等待开始时间（微秒）
    do
    {
        IoTGpioGetInputVal(g_echo_io, &level);
        if (level == IOT_GPIO_VALUE1)
        {
            break;  // 检测到高电平，跳出等待
        }
        // 检查是否超时（当前时间 - 开始时间 > 超时阈值）
        if (uapi_systick_get_us() - start_time_us > WAIT_HIGH_TIMEOUT_US)
        {
            *distance_cm = -1.0f;  // 等待ECHO高电平超时（无遮挡）
            // printf("[Ultrasonic] Wait ECHO high timeout.\n");
            return IOT_SUCCESS;
        }
    } while (1);

    // --- 3. 测量ECHO高电平持续时间（Systick精准计时）---
    const uint32_t MAX_PULSE_US = 50000;  // 50ms超时（对应最大距离≈8.5米）
    start_time_us = uapi_systick_get_us();  // 记录高电平开始时间
    do
    {
        IoTGpioGetInputVal(g_echo_io, &level);
        if (level == IOT_GPIO_VALUE0)
        {
            end_time_us = uapi_systick_get_us();  // 记录高电平结束时间
            break;
        }
        // 检查是否超时（高电平持续时间过长）
        if (uapi_systick_get_us() - start_time_us > MAX_PULSE_US)
        {
            *distance_cm = -2.0f;  // 测量超时（距离过远或传感器异常）
            // printf("[Ultrasonic] Measure pulse timeout.\n");
            return IOT_SUCCESS;
        }
    } while (1);

    // --- 4. 计算距离（声音速度343m/s = 0.0343cm/us，往返距离/2）---
    time_elapsed_us = end_time_us - start_time_us;  // 高电平持续时间（微秒）
    *distance_cm = (time_elapsed_us * 0.0343f) / 2.0f;

    // --- 5. 过滤无效值（超声波模块典型有效范围：2~400cm）---
    if (isnan(*distance_cm) || isinf(*distance_cm) || *distance_cm < 2.0f || *distance_cm > 400.0f)
    {
        *distance_cm = -2.0f;  // 无效距离
        // printf("[Ultrasonic] Invalid distance: %.2fcm\n", *distance_cm);
    }
    else
    {
        // printf("[Ultrasonic] Measured distance: %.2fcm\n", *distance_cm);
    }

    return IOT_SUCCESS;
}