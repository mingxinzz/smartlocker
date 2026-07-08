#include "cmsis_os2.h"
#include "errcode.h"
#include "iot_uart.h"
#include "ohos_init.h"
#include "ohos_sle_common.h"
#include "ohos_sle_connection_manager.h"
#include "ohos_sle_device_discovery.h"
#include "ohos_sle_errcode.h"
#include "ohos_sle_ssap_client.h"
#include "ohos_sle_ssap_server.h"
#include "osal_addr.h"
#include "osal_debug.h"
#include "osal_task.h"
#include "pinctrl.h"
#include "securec.h"
#include "sle_common.h"
#include "sle_connection_manager.h"
#include "sle_device_discovery.h"
#include "sle_errcode.h"
#include "sle_server_lib.h"
#include "soc_osal.h"
#include "uart.h"
#include "charging_pile.h"

uint8_t send_date[200] = ">>>sle:from server";
void sle_rx_server(void *arg)
{
    unused(arg);
    while (1)
    {
        if (g_sle_new_data_ready == true)
        {
            printf("sle rev date:%s", g_sle_rx_data);
            g_sle_new_data_ready = false;
        }
        osDelay(1);
    }
}
void sle_tx_server(void *arg)
{
    unused(arg);
    while (1)
    {
        sle_server_send_report_by_handle(distanceData, sizeof(distanceData));
        osDelay(100);
    }
}
static void sle_server_app(void)
{
    sle_server_init();
    osThreadAttr_t rx_attr = {0};
    rx_attr.name = "sle_rx_server";
    rx_attr.stack_size = 8192;
    rx_attr.priority = osPriorityNormal;
    osal_kthread_lock();
    if (osThreadNew(sle_rx_server, NULL, &rx_attr) == NULL)
    {
        printf("[LedTest] Failed to create led_pwm_main thread!\n");
    }
    osal_kthread_unlock();

    osThreadAttr_t tx_attr = {0};
    tx_attr.name = "sle_tx_server";
    tx_attr.stack_size = 8192;
    tx_attr.priority = osPriorityNormal;
    osal_kthread_lock();
    if (osThreadNew(sle_tx_server, NULL, &tx_attr) == NULL)
    {
        printf("[LedTest] Failed to create led_pwm_main thread!\n");
    }
    osal_kthread_unlock();
}

 //APP_FEATURE_INIT(sle_server_app);