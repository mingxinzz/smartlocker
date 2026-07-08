#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include "cmsis_os2.h"
#include "iot_gpio.h"
#include "ohos_init.h"
#include "tm1650.h"
#include "iot_gpio_ex.h"
#include "iot_errno.h"
#include "charging_pile.h"
#include "aht30.h"
#include "systick.h"
#include "iot_uart.h"
#include "uart.h"
// ========================== 全局配置区 ==========================
#define TM1650_VALID_DIG1       TM1650_DIG1    // 左位数码管
#define TM1650_VALID_DIG2       TM1650_DIG2    // 右位数码管
#define VALID_DIGIT_COUNT       2

#define RED_LED_GPIO            IOT_IO_NAME_GPIO_1
#define GREEN_LED_GPIO          IOT_IO_NAME_GPIO_4
#define YELLOW_LED_GPIO         IOT_IO_NAME_GPIO_13
#define GPIO_LOW                0
#define GPIO_HIGH               1

// 舵机配置 (GPIO4, 软件PWM, 50Hz)
#define SERVO_GPIO      IOT_IO_NAME_GPIO_4
#define SERVO_US_OPEN   1500   // 开门 90°
#define SERVO_US_CLOSE   500   // 关门 0°
#define SERVO_PERIOD_US 20000  // 50Hz = 20000us

// 语音模块配置 (SU-03T, UART2, 115200)
// SU-03T: AA 55 [ID] 55 AA
#define VOICE_UART_ID   2
static const uint8_t VOICE_OPEN[]  = {0xAA,0x55,0x01,0x55,0xAA};
static const uint8_t VOICE_CLOSE[] = {0xAA,0x55,0x02,0x55,0xAA};
static const uint8_t VOICE_ALERT[] = {0xAA,0x55,0x03,0x55,0xAA};  // 关门提醒
#define VOICE_CMD_LEN   5

// ========================== 全局变量 ==========================
int LED = 0;                          // 0=红(占用) 1=黄(门开) 2=绿(空闲)
int time = 0;
static float distance = 0.0f;

// ========================== LED 驱动函数 ==========================
int LED_init(void)
{
    int ret;
    ret = IoTGpioInit(RED_LED_GPIO);
    if (ret != IOT_SUCCESS) {
        printf("[LED] IoTGpioInit(RED_LED_GPIO) failed! ret=%u\n", ret);
        return ret;
    }
    ret = IoSetFunc(RED_LED_GPIO, 0);
    if (ret != IOT_SUCCESS) {
        printf("[LED] IoSetFunc(RED_LED_GPIO) failed! ret=%u\n", ret);
        return ret;
    }
    ret = IoTGpioSetDir(RED_LED_GPIO, IOT_GPIO_DIR_OUT);
    if (ret != IOT_SUCCESS) {
        printf("[LED] IoTGpioSetDir(RED_LED_GPIO) failed! ret=%u\n", ret);
        return ret;
    }

    // GPIO4 已改用于舵机，绿灯初始化已禁用
    // ret = IoTGpioInit(GREEN_LED_GPIO);
    // ...
    // ret = IoTGpioInit(YELLOW_LED_GPIO);
    // ...

    ret = IoTGpioInit(YELLOW_LED_GPIO);
    if (ret != IOT_SUCCESS) {
        printf("[LED] IoTGpioInit(YELLOW_LED_GPIO) failed! ret=%u\n", ret);
        return ret;
    }
    ret = IoSetFunc(YELLOW_LED_GPIO, 0);
    if (ret != IOT_SUCCESS) {
        printf("[LED] IoSetFunc(YELLOW_LED_GPIO) failed! ret=%u\n", ret);
        return ret;
    }
    ret = IoTGpioSetDir(YELLOW_LED_GPIO, IOT_GPIO_DIR_OUT);
    if (ret != IOT_SUCCESS) {
        printf("[LED] IoTGpioSetDir(YELLOW_LED_GPIO) failed! ret=%u\n", ret);
        return ret;
    }

    return IOT_SUCCESS;
}

void Light(int LED)
{
    if (LED == 0) {
        // 红灯：格口有物占用
        IoTGpioSetOutputVal(RED_LED_GPIO, GPIO_HIGH);
        IoTGpioSetOutputVal(YELLOW_LED_GPIO, GPIO_LOW);
    } else if (LED == 1) {
        // 黄灯：柜门打开中
        IoTGpioSetOutputVal(YELLOW_LED_GPIO, GPIO_HIGH);
        IoTGpioSetOutputVal(RED_LED_GPIO, GPIO_LOW);
    } else if (LED == 2) {
        // 绿灯已停用(GPIO4→舵机)，空闲时亮黄灯
        IoTGpioSetOutputVal(RED_LED_GPIO, GPIO_LOW);
        IoTGpioSetOutputVal(YELLOW_LED_GPIO, GPIO_HIGH);
    } else {
        printf("[LED] LED code error! \n");
    }
}

// ========================== 数码管驱动函数 ==========================
int LED_Time(int time)
{
    TM1650_bright(TM1650_BRIGHT3);

    int tens = time / 10;
    int units = time % 10;

    TM1650_print(TM1650_VALID_DIG1, tens);
    if (time % 10 == 0) {
        TM1650_pointPrint(TM1650_VALID_DIG2, units, ENABLE);
    } else {
        TM1650_pointPrint(TM1650_VALID_DIG2, units, DISABLE);
    }

    return IOT_SUCCESS;
}

char distanceData[15] = {0};

// ========================== 超声波检测线程 ==========================
void Ultrasonic_main(void *arg)
{
    (void)arg;
    osDelay(300);

    if (Ultrasonic_Init(IOT_IO_NAME_GPIO_14, IOT_IO_NAME_GPIO_3) != IOT_SUCCESS) {
        printf("[Ultrasonic] Init failed!\n");
    } else {
        printf("[Ultrasonic] Init succeeded.\n");
    }
    osDelay(200);

    while (1) {
        if (Ultrasonic_MeasureDistance(&distance) == IOT_SUCCESS) {
            if (distance == -1.0f) {
                // printf("[Ultrasonic] No obstacle detected.\n");
            } else if (distance == -2.0f) {
                // printf("[Ultrasonic] Invalid distance.\n");
            } else if (distance > 0.0f) {
                sprintf(distanceData, "%.2f", distance);
                // printf("[Ultrasonic] Distance: %s cm\n", distanceData);
            }
        } else {
            // printf("[Ultrasonic] Measure failed.\n");
        }

        osDelay(50);
    }
}

int pile_time = 0;

// ========================== 舵机软件PWM线程 ==========================
static int servo_pulse_us = 1000;
static int servo_target_us = 1000;
static int servo_remain_ms = 0;

void Servo_task(void *arg)
{
    (void)arg;
    IoTGpioInit(SERVO_GPIO);
    IoSetFunc(SERVO_GPIO, 2);
    IoTGpioSetDir(SERVO_GPIO, IOT_GPIO_DIR_OUT);

    while (1) {
        if (servo_remain_ms > 0) {
            servo_pulse_us = servo_target_us;
            IoTGpioSetOutputVal(SERVO_GPIO, 1);
            uapi_systick_delay_us(servo_pulse_us);
            IoTGpioSetOutputVal(SERVO_GPIO, 0);
            uapi_systick_delay_us(SERVO_PERIOD_US - servo_pulse_us);
            servo_remain_ms -= 20;
        } else {
            IoTGpioSetOutputVal(SERVO_GPIO, 0);
            osDelay(1);
        }
    }
}

void Servo_Open(void)  { servo_target_us = SERVO_US_OPEN;  servo_remain_ms = 1000; }
void Servo_Close(void) { servo_target_us = SERVO_US_CLOSE; servo_remain_ms = 1000; }

// ========================== 语音 + 软件串口 ==========================
static int last_door_open = 0;

static char uart_rx_buf[64];
static int  uart_rx_len = 0;

static void Uart_Rx_Callback(uint8_t *data, uint32_t len)
{
    printf("[RX] %d bytes:", len); for (uint32_t j=0; j<len && j<8; j++) printf(" %02X", data[j]); printf("\n");
    printf("[RX] %d bytes:", len); for (uint32_t j=0; j<len && j<8; j++) printf(" %02X", data[j]); printf("\n");
    for (uint32_t i = 0; i < len; i++) {
        char c = (char)data[i];
        if (c == '\n' || c == '\r') {
            if (uart_rx_len > 0) {
                uart_rx_buf[uart_rx_len] = '\0';
                printf("[PI] recv: '%s'\n", uart_rx_buf);
                if (strstr(uart_rx_buf, "OPEN") || strstr(uart_rx_buf, "A01")) {
                    printf("[PI] unlock!\n");
                    strncpy(g_door_override, "open", sizeof(g_door_override) - 1);
                } else if (strstr(uart_rx_buf, "CLOSE")) {
                    printf("[PI] lock!\n");
                    strncpy(g_door_override, "closed", sizeof(g_door_override) - 1);
                }
            }
            uart_rx_len = 0;
        } else {
            uart_rx_buf[uart_rx_len++] = c;
            uart_rx_buf[uart_rx_len] = '\0';
            if (uart_rx_len >= 6 && strstr(uart_rx_buf, "OPEN_") != NULL) {
                printf("[PI] recv: '%s'\n", uart_rx_buf);
                printf("[PI] unlock!\n");
                strncpy(g_door_override, "open", sizeof(g_door_override) - 1);
                uart_rx_len = 0;
            } else if (uart_rx_len >= 5 && strstr(uart_rx_buf, "CLOSE") != NULL) {
                printf("[PI] recv: 'CLOSE'\n");
                printf("[PI] lock!\n");
                strncpy(g_door_override, "closed", sizeof(g_door_override) - 1);
                uart_rx_len = 0;
            }
            if (uart_rx_len >= (int)sizeof(uart_rx_buf) - 1) uart_rx_len = 0;
        }
    }
}

static void Voice_Init(void)
{
    uapi_uart_deinit((uart_bus_t)VOICE_UART_ID);

    uart_pin_config_t pin_cfg = { .tx_pin = 8, .rx_pin = 7, .cts_pin = PIN_NONE, .rts_pin = PIN_NONE };
    uart_attr_t u_attr = { .baud_rate = 115200, .data_bits = UART_DATA_BIT_8, .stop_bits = UART_STOP_BIT_1, .parity = UART_PARITY_NONE };
    static uint8_t rx_buf[256];
    uart_buffer_config_t buf_cfg = { .rx_buffer = rx_buf, .rx_buffer_size = sizeof(rx_buf) };

    uapi_uart_init((uart_bus_t)VOICE_UART_ID, &pin_cfg, &u_attr, NULL, &buf_cfg);
    uapi_uart_register_rx_callback(VOICE_UART_ID, UART_RX_CONDITION_FULL_OR_IDLE, 1, Uart_Rx_Callback);
}

static void Voice_Play(uint8_t *cmd)
{
    printf("[VOICE] send: %02X %02X %02X %02X %02X\n", cmd[0],cmd[1],cmd[2],cmd[3],cmd[4]);
    for (int i = 0; i < VOICE_CMD_LEN; i++) {
        IoTUartWrite(VOICE_UART_ID, &cmd[i], 1);
        osDelay(1);  // 10ms 字节间延迟
    }
}

// ========================== 外卖柜主控线程 ==========================
void Smart_Transportation_main(void *arg)
{
    (void)arg;
    osDelay(500);

    TM1650_init();
    LED_init();

    // 舵机软件PWM线程
    osThreadAttr_t servo_attr = {0};
    servo_attr.name = "servo_task";
    servo_attr.stack_size = 2048;
    servo_attr.priority = osPriorityNormal;
    osThreadNew(Servo_task, NULL, &servo_attr);

    // 语音模块初始化
    Voice_Init();

    // AHT30 校准（I2C 与 OLED 共用，OLED 先初始化完成）
    osDelay(200);
    int aht30_ok = (AHT30_Calibrate() == 0);
    if (aht30_ok) printf("[LOCKER] AHT30 ready.\n");

    int aht_loop = 0;
    while (1) {
        // 每2次循环读一次 AHT30（2秒一次）
        if (aht30_ok && ++aht_loop >= 2) {
            aht_loop = 0;
            static float aht_temp = 26.5f, aht_humi = 55.0f;
            if (AHT30_StartMeasure() == 0) {
                osDelay(8);
                if (AHT30_GetMeasureResult(&aht_temp, &aht_humi) == 0) {
                    sprintf(g_temperature, "%.1f", aht_temp);
                    sprintf(g_humidity, "%.1f", aht_humi);
                }
            }
        }
        // 判断格口占用（超声波 < 40cm）
        float dist_cm = 0.0f;
        sscanf(distanceData, "%f", &dist_cm);
        int occupied = (dist_cm > 0.0f && dist_cm < 30.0f) ? 1 : 0;

        // 门状态：超声波检测=门关，云平台命令可覆盖（单次生效）
        int door_open = occupied ? 0 : 1;
        // 云命令后等 CLOSE→OPEN→CLOSE 周期完成才触发舵机，其他情况不触发
        static int cmd_trig = 0, cyc = 0, armed = 0;
        static int remind_timer = 0, door_was_open = 0;
        if (g_door_override[0] == 'o') { cmd_trig = 1; cyc = door_open ? 0 : 1; armed = 1;
            remind_timer = 3; door_was_open = 0;          // 3s 提醒倒计时
            memset(g_door_override, 0, sizeof(g_door_override)); }
        if (g_door_override[0] == 'c') { cmd_trig = -1; cyc = door_open ? 0 : 1; armed = 1;
            remind_timer = 0; memset(g_door_override, 0, sizeof(g_door_override)); }
        if (armed && door_open != last_door_open) {
            if (!door_open && cyc == 1) cyc = 2;
            else if (door_open && cyc == 0) cyc = 1;
        }
        last_door_open = door_open;
        // 开门后倒计时，超时未关门则提醒
        if (remind_timer > 0 && door_open) { door_was_open = 1; remind_timer--; }
        if (remind_timer == 0 && door_was_open) {
            Voice_Play((uint8_t*)VOICE_ALERT); remind_timer = -1; door_was_open = 0;
        }
        // 按键变化时清除云平台覆盖（仅触发一次）
        static int last_key = 0;
        if ((adc_key == 4 || adc_key == 5 || adc_key == 6) && adc_key != last_key) {
            memset(g_door_override, 0, sizeof(g_door_override));
        }
        last_key = adc_key;

        // 判断存件状态（仅用于计时）
        int is_deposited = (strcmp(g_order_status, "deposited") == 0) ? 1 : 0;

        // ---- 计时 ----
        if (is_deposited) {
            pile_time++;
        } else {
            pile_time = 0;
        }

        // ---- LED ----
        if (occupied) {
            LED = 1; // 黄灯：有物=门关
        } else {
            LED = 0; // 红灯：无物=门开
        }
        Light(LED);

        // ---- 语音播报 + 舵机（云命令 或 周期完成） ----
        int trig = (cmd_trig || cyc == 2);
        int dir = cmd_trig;
        if (trig) {
            // 语音
            if (dir == 1) Voice_Play((uint8_t*)VOICE_OPEN);
            else if (dir == -1) Voice_Play((uint8_t*)VOICE_CLOSE);
            else Voice_Play((uint8_t*)VOICE_CLOSE);
            // 舵机
            int was_cycle = (cyc == 2);
            if (dir == 1) Servo_Open();
            else if (dir == -1) Servo_Close();
            else Servo_Close();
            cyc = 0;
            cmd_trig = 0;
            if (was_cycle) armed = 0;
        }

        // ---- 数码管显示 ----
        if (is_deposited) {
            LED_Time(pile_time / 60);  // 分钟
        } else if (door_open) {
            TM1650_print(TM1650_VALID_DIG1, 0);   // O
            TM1650_print(TM1650_VALID_DIG2, 0);
        } else {
            LED_Time(0);  // 00
        }

        osDelay(100);
    }
}

// ========================== 应用入口 ==========================
static void Smart_Transportation_example(void)
{
    osThreadAttr_t attr = {0};
    attr.name = "Smart_Transportation_main";
    attr.stack_size = 4096;
    attr.priority = osPriorityNormal;
    if (osThreadNew(Smart_Transportation_main, NULL, &attr) == NULL) {
        printf("[Transportation] Create Transportation Thread Failed！\n");
    }

    osThreadAttr_t attr2 = {0};
    attr2.name = "Ultrasonic_main";
    attr2.stack_size = 4096;
    attr2.priority = osPriorityNormal;
    if (osThreadNew(Ultrasonic_main, NULL, &attr2) == NULL) {
        printf("[Ultrasonic] Create Ultrasonic Thread Failed！\n");
    }
}

APP_FEATURE_INIT(Smart_Transportation_example);
