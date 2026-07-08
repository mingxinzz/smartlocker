# 星闪套件PRO版OpenHarmonyOS外设开发-ADC设备-按键

## 实验内容

本例程演示如何在星闪套件PRO版上使用 ADC 接口，读取IO引脚上的电压值，并根据电压范围识别不同按键的按下状态。

## 程序设计

本例程创建一个名为adc_key_main的独立任务线程，周期性地读取指定ADC通道的电压值（单位：毫伏），并根据预设的电压区间判断当前按下的物理按键类型（如“UP”、“Down”、“K1”~“K3”或“Mid Key”）。

### API分析
**头文件**
```c
#include <stdio.h>
#include "ohos_init.h"
#include "cmsis_os2.h"
#include "adc.h"
#include "adc_porting.h"
#include "common_def.h"
#include "soc_osal.h"
```

**API功能介绍**


| API名称                                                      | 说明                                                         |
| ------------------------------------------------------------ | ------------------------------------------------------------ |
| uapi_adc_init                               | 初始化ADC模块                                               |
| adc_port_read | 从指定ADC通道读取电压值（单位:mv）|

### 软件设计
**主要代码分析**
在adc_key_example函数中，配置线程属性并创建adc_key_main线程用于持续检测ADC按键输入。
```c
static void adc_key_example(void)
{
    osThreadAttr_t attr = {0};
    attr.name = "adc_key_main";
    attr.stack_size = 4096;
    attr.priority = osPriorityNormal;

    if (osThreadNew(adc_key_main, NULL, &attr) == NULL)
    {
         printf("[ADCKeyTest] Failed to create adc_key_main thread!\n");
    }
}
```
在adc_key_main线程函数中，首先初始化ADC模块，随后进入无限循环，每10ms读取一次ADC通道2的电压值，并根据电压范围判断并打印对应的按键名称。
```c
void adc_key_main(void *arg)
{
    (void)arg;
    uint16_t voltage = 0;
    adc_init();
    for (;;)
    {
        adc_read_channel(&voltage);
        osDelay(10);
    }
}
```
在adc_read_channel函数中，读取ADC通道值并通过电压范围映射不同的按键并打印信息。
```c
int adc_read_channel(uint16_t *voltage_mV)
{
    int ret = adc_port_read(ADC_CHANNEL, voltage_mV);
    if (ret == 0)
    {
        printf("[ADC] Channel %d: %u mV\r\n", ADC_CHANNEL, *voltage_mV);
    }
    else
    {
        printf("[ADC] Read failed on channel %d, error code: %d\r\n", ADC_CHANNEL, ret);
    }

    if (*voltage_mV >= 2500 && *voltage_mV <= 2900)
    {
        printf("Mid Key!\r\n");
    }
    else if (*voltage_mV >= 2000 && *voltage_mV <= 2300)
    {
        printf("UP Key!\r\n");
    }
    else if (*voltage_mV >= 1500 && *voltage_mV <= 1800)
    {
        printf("Down Key!\r\n");
    }
    else if (*voltage_mV >= 0 && *voltage_mV <= 200)
    {
        printf("K1 Key!\r\n");
    }
    else if (*voltage_mV >= 400 && *voltage_mV <= 700)
    {
        printf("K2 Key!\r\n");
    }
    else if (*voltage_mV >= 850 && *voltage_mV <= 1150)
    {
        printf("K3 Key!\r\n");
    }
}
```
## 编译调试
1. 将b4_adc_key目录复制到openharmony源码的`applications\sample\wifi-iot\app`目录下。

2. 修改openharmony源码的`applications\sample\wifi-iot\app\BUILD.gn`文件，将其中的 `features` 改为：
```
 features = [
         ...
        "b4_adc_key:adc_key_example",
         ...
    ]
```

3. 在`device\soc\hisilicon\ws63v100\sdk\build\config\target_config\ws63\config.py`文件中，找到`'ws63-liteos-app'`部分，在其`'ram_component'`中，添加以下代码：
```
"adc_key_example"
```

4. 在`device\soc\hisilicon\ws63v100\sdk\libs_url\ws63\cmake\ohos.cmake`文件中，找到`"ws63-liteos-app"`部分，在其`set(COMPONENT_LIST`部分，添加以下代码：
```
"adc_key_example"
```

5. 在Openharmony 根目录下执行 `rm -rf out && hb set -p nearlink_dk_3863 && hb build -f`

### 运行结果

例程代码编译烧写到开发板后，设置串口助手波特率为 115200，即可查看如下日志

```
[ADC] Channel 2:3200 mv
# 如有对应按键按下
K3 Key!
```