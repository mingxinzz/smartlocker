#ifndef ULTRASONIC_H
#define ULTRASONIC_H

#include <stdint.h>
#include "iot_errno.h"

// 补充定时器句柄类型定义（兼容系统，实际未使用硬件定时器）
#ifndef TIMER_HANDLE_T_DEFINED
#define TIMER_HANDLE_T_DEFINED
typedef void *timer_handle_t;
#endif

/**
 * @brief  超声波初始化（指定TRIG和ECHO引脚，初始化Systick定时器）
 * @param  trig_io: TRIG引脚（输出）
 * @param  echo_io: ECHO引脚（输入）
 * @retval 操作结果: IOT_SUCCESS=成功, IOT_FAILURE=失败
 */
uint32_t Ultrasonic_Init(uint32_t trig_io, uint32_t echo_io);

/**
 * @brief  测量距离（用Systick定时器计时，替代软件延时）
 * @param  distance_cm: 距离结果（单位：cm），异常值：-1=等待ECHO超时，-2=测量超时/无效值
 * @retval 操作结果: IOT_SUCCESS=成功, IOT_FAILURE=失败
 */
uint32_t Ultrasonic_MeasureDistance(float *distance_cm);

#endif // ULTRASONIC_H