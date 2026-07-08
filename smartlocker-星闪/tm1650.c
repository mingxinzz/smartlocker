#include "tm1650.h"
#include "iot_gpio.h"
#include "iot_errno.h"
#include <stdio.h>
#include <stddef.h>

// -------------------------- 数码管阴码表（与原驱动一致：0-9）--------------------------
const uint8_t number[10] = {0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d, 0x07, 0x7f, 0x6f};

// -------------------------- 内部函数声明（软件IIC时序+辅助函数）--------------------------
static void TM1650_DelayUs(uint32_t us);       // 微秒延时（RISC-V架构）
static void TM1650_SetSCL(uint8_t level);      // 设置SCL电平
static void TM1650_SetSDA(uint8_t level);      // 设置SDA电平
static uint8_t TM1650_ReadSDA(void);           // 读取SDA电平
static void TM1650_I2C_Start(void);            // IIC起始条件
static void TM1650_I2C_Stop(void);             // IIC停止条件
static void TM1650_I2C_SendByte(uint8_t byte); // IIC发送1字节
static uint8_t TM1650_I2C_ReceiveAck(void);    // IIC接收应答

// -------------------------- 微秒延时（RISC-V架构，已校准，与之前IIC/超声波一致）--------------------------
static void TM1650_DelayUs(uint32_t us)
{
    const uint32_t CYCLES_PER_US = 15; // 需根据CPU主频校准（15MHz对应15周期/微秒）
    uint64_t cycles = (uint64_t)us * CYCLES_PER_US;
    volatile uint64_t i;
    for (i = 0; i < cycles; i++)
    {
        __asm__ volatile("addi x0, x0, 0"); // RISC-V空指令，避免编译器优化
    }
}

// -------------------------- GPIO操作封装（适配鸿蒙API）--------------------------
static void TM1650_SetSCL(uint8_t level)
{
    if (level == 1)
        IoTGpioSetOutputVal(TM1650_SCL_PIN, IOT_GPIO_VALUE1);
    else
        IoTGpioSetOutputVal(TM1650_SCL_PIN, IOT_GPIO_VALUE0);
    TM1650_DelayUs(10); // 保持时序与原驱动一致（10us延时）
}

static void TM1650_SetSDA(uint8_t level)
{
    if (level == 1)
        IoTGpioSetOutputVal(TM1650_SDA_PIN, IOT_GPIO_VALUE1);
    else
        IoTGpioSetOutputVal(TM1650_SDA_PIN, IOT_GPIO_VALUE0);
    TM1650_DelayUs(10);
}

static uint8_t TM1650_ReadSDA(void)
{
    IotGpioValue level;
    IoTGpioGetInputVal(TM1650_SDA_PIN, &level);
    TM1650_DelayUs(10);
    return (level == IOT_GPIO_VALUE1) ? 1 : 0;
}

// -------------------------- 软件IIC时序实现（带任务锁保护）--------------------------
static void TM1650_I2C_Start(void)
{
    // 锁定任务调度，防止时序被打断
    uint32_t lock_state = osKernelLock();
    if (lock_state == osError)
    {
        printf("[TM1650] I2C Start lock failed!\n");
        return;
    }

    // 起始条件：SCL高→SDA高→低
    TM1650_SetSDA(1);
    TM1650_SetSCL(1);
    TM1650_SetSDA(0);
    TM1650_SetSCL(0); // 拉低SCL，占用总线

    // 解锁调度
    osKernelRestoreLock(lock_state);
}

static void TM1650_I2C_Stop(void)
{
    // 锁定任务调度
    uint32_t lock_state = osKernelLock();
    if (lock_state == osError)
    {
        printf("[TM1650] I2C Stop lock failed!\n");
        return;
    }

    // 停止条件：SCL低→SDA低→高
    TM1650_SetSDA(0);
    TM1650_SetSCL(1);
    TM1650_SetSDA(1);

    // 解锁调度
    osKernelRestoreLock(lock_state);
}

static void TM1650_I2C_SendByte(uint8_t byte)
{
    // 锁定任务调度
    uint32_t lock_state = osKernelLock();
    if (lock_state == osError)
    {
        printf("[TM1650] I2C SendByte lock failed!\n");
        return;
    }

    // 逐位发送8字节（高位在前）
    for (uint8_t i = 0; i < 8; i++)
    {
        TM1650_SetSDA((byte & (0x80 >> i)) ? 1 : 0); // 取当前位
        TM1650_SetSCL(1);                            // SCL高，从机读取
        TM1650_SetSCL(0);                            // SCL低，准备下一位
    }

    // 解锁调度
    osKernelRestoreLock(lock_state);
}

static uint8_t TM1650_I2C_ReceiveAck(void)
{
    uint8_t ack = 1; // 默认NACK

    // 锁定任务调度
    uint32_t lock_state = osKernelLock();
    if (lock_state == osError)
    {
        printf("[TM1650] I2C ReceiveAck lock failed!\n");
        return ack;
    }

    // 接收应答位
    TM1650_SetSDA(1); // 释放SDA
    TM1650_SetSCL(1); // SCL高，读取应答
    ack = TM1650_ReadSDA();
    TM1650_SetSCL(0); // SCL低，结束应答

    // 解锁调度
    osKernelRestoreLock(lock_state);

    return ack;
}

// -------------------------- TM1650核心功能实现（与原驱动逻辑一致）--------------------------
/**
 * @brief  初始化TM1650（IIC引脚+亮度+清空显示）
 */
void TM1650_init(void)
{
    // 1. 初始化SCL引脚（IO00，输出模式，GPIO功能）
    IoTGpioInit(TM1650_SCL_PIN);
    IoSetFunc(TM1650_SCL_PIN, IOT_IO_FUNC_GPIO_0_GPIO); // WS63芯片IO00的GPIO功能
    IoTGpioSetDir(TM1650_SCL_PIN, IOT_GPIO_DIR_OUT);
    TM1650_SetSCL(1); // 初始高电平（释放总线）

    // 2. 初始化SDA引脚（IO10，输出模式，上拉使能，GPIO功能）
    IoTGpioInit(TM1650_SDA_PIN);
    IoSetFunc(TM1650_SDA_PIN, IOT_IO_FUNC_GPIO_10_GPIO); // WS63芯片IO10的GPIO功能
    IoTGpioSetDir(TM1650_SDA_PIN, IOT_GPIO_DIR_OUT);
    IoSetPull(TM1650_SDA_PIN, IOT_IO_PULL_DOWN); // IIC总线必须上拉
    TM1650_SetSDA(1); // 初始高电平（释放总线）

    // 3. 初始化亮度和清空显示
    TM1650_bright(TM1650_BRIGHT5); // 默认5级亮度
    TM1650_clear();                 // 清空显存
    printf("[TM1650] Init success (SCL=IO00, SDA=IO10)!\n");
}

/**
 * @brief  设置TM1650亮度
 * @param  param: 亮度参数（TM1650_BRIGHT1~8 / TM1650_DSP_OFF）
 */
void TM1650_bright(uint8_t param)
{
    TM1650_I2C_Start();
    TM1650_I2C_SendByte(TM1650_SLAVE_ADDR); // 发送从机地址（0x48）
    TM1650_I2C_ReceiveAck();                // 接收应答
    TM1650_I2C_SendByte(param);             // 发送亮度命令
    TM1650_I2C_ReceiveAck();                // 接收应答
    TM1650_I2C_Stop();
}

/**
 * @brief  清空数码管显示
 */
void TM1650_clear(void)
{
    for (uint8_t dig = TM1650_DIG1; dig <= TM1650_DIG4; dig++)
    {
        TM1650_print(dig, 10); // 10对应清空（段码0）
    }
}

/**
 * @brief  指定位置显示数字（无小数点）
 * @param  dig: 显示位置（TM1650_DIG1~4）
 * @param  seg_data: 显示数字（0~9，10=清空）
 */
void TM1650_print(uint8_t dig, uint8_t seg_data)
{
    TM1650_I2C_Start();
    // 显存地址：0x68 + dig*2（与原驱动一致）
    TM1650_I2C_SendByte(dig * 2 + 0x68);
    TM1650_I2C_ReceiveAck();

    if (seg_data == 10)
        TM1650_I2C_SendByte(0x00); // 清空当前位
    else if (seg_data < 10)
        TM1650_I2C_SendByte(number[seg_data]); // 发送数字段码
    else
        TM1650_I2C_SendByte(0x00); // 非法数字则清空

    TM1650_I2C_ReceiveAck();
    TM1650_I2C_Stop();
}

/**
 * @brief  指定位置显示数字（带小数点控制）
 * @param  dig: 显示位置（TM1650_DIG1~4）
 * @param  seg_data: 显示数字（0~9，10=清空，11=仅显示小数点）
 * @param  point: 是否开启小数点（ENABLE/DISABLE）
 */
void TM1650_pointPrint(uint8_t dig, uint8_t seg_data, uint8_t point)
{
    TM1650_I2C_Start();
    TM1650_I2C_SendByte(dig * 2 + 0x68); // 显存地址
    TM1650_I2C_ReceiveAck();

    if (seg_data == 10)
    {
        TM1650_I2C_SendByte(0x00); // 清空
    }
    else if (seg_data == 11)
    {
        TM1650_I2C_SendByte(0x80); // 仅显示小数点（最高位为1）
    }
    else if (seg_data < 10)
    {
        uint8_t seg = number[seg_data];
        if (point == ENABLE)
            seg |= 0x80; // 置位最高位，开启小数点
        TM1650_I2C_SendByte(seg);
    }
    else
    {
        TM1650_I2C_SendByte(0x00); // 非法数字则清空
    }

    TM1650_I2C_ReceiveAck();
    TM1650_I2C_Stop();
}

/**
 * @brief  直接写入段码（阴码）到指定位置
 * @param  dig: 显示位置（TM1650_DIG1~4）
 * @param  seg_data: 要写入的段码（如0x3f=0，0x06=1等）
 */
void TM1650_addPrint(uint8_t dig, uint8_t seg_data)
{
    TM1650_I2C_Start();
    TM1650_I2C_SendByte(dig * 2 + 0x68); // 显存地址
    TM1650_I2C_ReceiveAck();
    TM1650_I2C_SendByte(seg_data);       // 直接发送段码
    TM1650_I2C_ReceiveAck();
    TM1650_I2C_Stop();
}

/**
 * @brief  灯段测试（逐个点亮指定位置的灯段）
 * @param  dig: 测试位置（TM1650_DIG1~4）
 */
void TM1650_lambLineTest(uint8_t dig)
{
    for (int i = 1; i <= 64; i *= 2)
    {
        TM1650_addPrint(dig, i);
        osDelay(40); // 鸿蒙延时函数（毫秒）
    }
    TM1650_pointPrint(dig, 11, ENABLE); // 测试小数点
    osDelay(40);
    TM1650_clear();
}

/**
 * @brief  显示4位以内数字（右对齐，前补0）
 * @param  num: 要显示的数字（0~9999）
 */
void TM1650_showNum(int num)
{
    // 处理负数（显示为0）
    if (num < 0)
        num = 0;
    // 处理超过4位的数字（显示为9999）
    if (num > 9999)
        num = 9999;

    // 分解个位、十位、百位、千位
    int ge = num % 10;
    int shi = (num / 10) % 10;
    int bai = (num / 100) % 10;
    int qian = (num / 1000) % 10;

    // 右对齐显示（DIG4=个位，DIG1=千位）
    TM1650_print(TM1650_DIG4, ge);
    TM1650_print(TM1650_DIG3, shi);
    TM1650_print(TM1650_DIG2, bai);
    TM1650_print(TM1650_DIG1, qian);
}