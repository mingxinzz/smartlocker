 /*
 Copyright (C) 2024 iSoftStone Open Source Organization .
 Licensed under the Apache License, Version 2.0 (the "License");
 you may not use this file except in compliance with the License.
 You may obtain a copy of the License at

     http://www.apache.org/licenses/LICENSE-2.0

 Unless required by applicable law or agreed to in writing, software
 distributed under the License is distributed on an "AS IS" BASIS,
 WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 See the License for the specific language governing permissions and
 limitations under the License.
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "ohos_init.h"
#include "cmsis_os2.h"
#include "cJSON.h"
#include "MQTTClient.h"
#include "mqtt_ohos.h"
#include "charging_pile.h"

#define MAX_BUFFER_LENGTH 512
#define MAX_STRING_LENGTH  512
#define ORDER_TIMEOUT_M    30   // 超时 30 分钟

/* ========== 外卖柜云平台可控属性（初始默认值）========== */
char g_temperature[10]     = "26.5";     // 柜内温度
char g_humidity[10]        = "55.0";     // 柜内湿度
char g_compartment_id[10]  = "A01";      // 当前格口编号
char g_order_id[30]        = "";          // 订单号（云平台下发）
char g_order_status[20]    = "idle";      // idle / deposited / picked_up
char g_door_override[10]   = "";          // 远程开门指令，非空=强制开/关
char g_code[10]            = "";          // 4位存取餐码

/* ========== WiFi 配置 ========== */
#define SSID "4207"
#define PSK "guet@4207"

/* ========== MQTT 连接参数 ========== */
#define MQTT_SERVER_IP   "05028f5103.st1.iotda-device.cn-south-1.myhuaweicloud.com"
#define MQTT_SERVER_PORT "1883"
#define DEVICE_ID       "6a2b7144c00ccb6d4b5bad12_Food_Locker"
#define MQTT_USER_NAME  DEVICE_ID
#define MQTT_CLIENT_ID  "6a2b7144c00ccb6d4b5bad12_Food_Locker_0_0_2026061205"
#define MQTT_PASSWORD   "fc128d65fd1ed470a0bd487b3f8dc114878aa1bd87640f4c855d19d3952c15c8"

/* ========== MQTT Topic ========== */
#define PUBLISH_TOPIC  "$oc/devices/" DEVICE_ID "/sys/properties/report"
#define SUBCRIB_TOPIC  "$oc/devices/" DEVICE_ID "/sys/commands/#"
#define RESPONSE_TOPIC "$oc/devices/" DEVICE_ID "/sys/commands/response"

/* ========== MQTT 客户端 ========== */
static MQTTClient client = {0};
static Network network = {0};
static unsigned char sendbuf[1024], readbuf[1024];
MQTTMessage message;
osMessageQueueId_t m_msg_queue;

/* ========== 接收云平台命令回调 ========== */
static void OnMessageArrived(MessageData *data)
{
    int rc;
    cJSON *root = NULL;
    cJSON *cmd_name = NULL;
    char *cmd_name_str = NULL;
    char *request_id_idx = NULL;
    char request_id[40] = {0};
    MQTTMessage message;
    char payload[MAX_BUFFER_LENGTH];
    char rsptopic[128] = {0};

    printf("Message arrived on topic %.*s: %.*s\n",
           data->topicName->lenstring.len, data->topicName->lenstring.data,
           data->message->payloadlen, data->message->payload);

    // 提取 request_id
    request_id_idx = strstr(data->topicName->lenstring.data, "request_id=");
    if (request_id_idx != NULL) {
        strncpy(request_id, request_id_idx + 11, 36);
    }

    // 构造 response topic
    sprintf(rsptopic, "%s/request_id=%s", RESPONSE_TOPIC, request_id);
    printf("rsptopic = %s\n", rsptopic);

    // 回复 success
    message.qos = 0;
    message.retained = 0;
    message.payload = payload;
    sprintf(payload, "{ \
      \"result_code\": 0, \
      \"response_name\": \"COMMAND_RESPONSE\", \
      \"paras\": { \
          \"result\": \"success\" \
      } \
      }");
    message.payloadlen = strlen(payload);

    if ((rc = MQTTPublish(&client, rsptopic, &message)) != 0) {
        printf("Return code from MQTT publish is %d\n", rc);
    }

    /* ========== 解析云平台下发命令 ========== */
    root = cJSON_ParseWithLength(data->message->payload, data->message->payloadlen);
    if (root != NULL) {
        cmd_name = cJSON_GetObjectItem(root, "command_name");
        if (cmd_name != NULL) {
            cmd_name_str = cJSON_GetStringValue(cmd_name);
            cJSON *paras = cJSON_GetObjectItem(root, "paras");
            char *value_str = NULL;

            if (paras != NULL) {
                cJSON *val = cJSON_GetObjectItem(paras, "value");
                if (val != NULL) value_str = cJSON_GetStringValue(val);
            }

            /* ---- set_temperature ---- */
            if (value_str && !strcmp(cmd_name_str, "set_temperature")) {
                strncpy(g_temperature, value_str, sizeof(g_temperature) - 1);
                printf("[CMD] temperature set to: %s\n", g_temperature);
            }
            /* ---- set_humidity ---- */
            else if (value_str && !strcmp(cmd_name_str, "set_humidity")) {
                strncpy(g_humidity, value_str, sizeof(g_humidity) - 1);
                printf("[CMD] humidity set to: %s\n", g_humidity);
            }
            /* ---- open_door（用户扫码取件）---- */
            else if (!strcmp(cmd_name_str, "open_door")) {
                if (paras != NULL) {
                    cJSON *locker = cJSON_GetObjectItem(paras, "locker");
                    if (locker != NULL) {
                        strncpy(g_compartment_id, cJSON_GetStringValue(locker),
                                sizeof(g_compartment_id) - 1);
                    }
                }
                strncpy(g_door_override, "open", sizeof(g_door_override) - 1);
                // 门开后订单自动完成
                if (g_order_status[0] != '\0' && strcmp(g_order_status, "idle")) {
                    strncpy(g_order_status, "picked_up", sizeof(g_order_status) - 1);
                    memset(g_order_id, 0, sizeof(g_order_id));
                }
                printf("[CMD] open door: %s\n", g_compartment_id);
            }
            /* ---- assign_order（骑手存件分配）---- */
            else if (!strcmp(cmd_name_str, "assign_order")) {
                if (paras != NULL) {
                    cJSON *locker = cJSON_GetObjectItem(paras, "locker");
                    cJSON *order  = cJSON_GetObjectItem(paras, "order_id");
                    if (locker != NULL) {
                        strncpy(g_compartment_id, cJSON_GetStringValue(locker),
                                sizeof(g_compartment_id) - 1);
                    }
                    if (order != NULL) {
                        strncpy(g_order_id, cJSON_GetStringValue(order),
                                sizeof(g_order_id) - 1);
                    }
                }
                strncpy(g_order_status, "deposited", sizeof(g_order_status) - 1);
                printf("[CMD] assign_order: locker=%s order=%s\n",
                       g_compartment_id, g_order_id);
            }
            /* ---- set_code（云平台下发存取餐码）---- */
            else if (!strcmp(cmd_name_str, "set_code")) {
                if (paras != NULL) {
                    cJSON *c = cJSON_GetObjectItem(paras, "code");
                    if (c != NULL) {
                        int code_val;
                        if (c->type == cJSON_Number) {
                            code_val = c->valueint;
                            sprintf(g_code, "%d", code_val);
                        } else {
                            code_val = atoi(cJSON_GetStringValue(c));
                            strncpy(g_code, cJSON_GetStringValue(c), sizeof(g_code) - 1);
                        }
                        if (code_val != -1) {
                            // 存餐
                            sprintf(g_order_id, "ORD%03d", (int)(osKernelGetTickCount() / 100));
                            strncpy(g_order_status, "deposited", sizeof(g_order_status) - 1);
                            printf("[CMD] deposit: code=%s order=%s\n", g_code, g_order_id);
                        } else {
                            // 取餐
                            strncpy(g_order_status, "idle", sizeof(g_order_status) - 1);
                            memset(g_order_id, 0, sizeof(g_order_id));
                            printf("[CMD] pickup: code cleared\n");
                        }
                    }
                }
            }
            /* ---- force_lock ---- */
            else if (!strcmp(cmd_name_str, "force_lock")) {
                strncpy(g_door_override, "closed", sizeof(g_door_override) - 1);
                printf("[CMD] force lock\n");
            }
            else {
                printf("[CMD] unknown command: %s\n", cmd_name_str);
            }
        }
        cJSON_Delete(root);
    }
}

/* ========== MQTT 主任务 ========== */
static void mqttDemoTask(void *arg)
{
    m_msg_queue = (osMessageQueueId_t) arg;

    // 连接 WiFi（失败重试）
    while (connect_to_hotspot(SSID, PSK) != 0) {
        printf("Connect to AP failed, retry...\r\n");
        osDelay(5000);
    }

    osDelay(100);

    // 初始化 MQTT
    NetworkInit(&network);
    MQTTClientInit(&client, &network, 200, sendbuf, sizeof(sendbuf), readbuf, sizeof(readbuf));

    const char *host = MQTT_SERVER_IP;
    unsigned short port = atoi(MQTT_SERVER_PORT);

    MQTTPacket_connectData connectData = MQTTPacket_connectData_initializer;
    int ret = NetworkConnect(&network, (char *)host, port);

    if (ret != 0) {
        printf("TCP Connect failed!,ret = %d\r\n", ret);
        return;
    }

    connectData.clientID.cstring = (char *)MQTT_CLIENT_ID;
    connectData.username.cstring = (char *)MQTT_USER_NAME;
    connectData.password.cstring = (char *)MQTT_PASSWORD;
    connectData.MQTTVersion = 4;
    connectData.keepAliveInterval = 60;  // 60秒心跳保活

reconnect:
    MQTTDisconnect(&client);
    NetworkDisconnect(&network);
    NetworkConnect(&network, (char *)host, port);
    if ((ret = MQTTConnect(&client, &connectData)) != 0) {
        printf("Connect MQTT Broker failed!,ret = %d\r\n", ret);
        osDelay(2000);
        goto reconnect;
    } else {
        printf("MQTT Connected!\r\n");
    }

    if ((ret = MQTTSubscribe(&client, SUBCRIB_TOPIC, QOS0, OnMessageArrived)) != 0) {
        printf("MQTTSubscribe failed: %d\r\n", ret);
        osDelay(2000);
        goto reconnect;
    } else {
        printf("MQTT Subscribe OK\r\n");
    }

    /* ========== 循环上报属性 ========== */
    while (1)
    {
        int rc;
        MQTTMessage message;
        char payload[MAX_BUFFER_LENGTH] = {0};

        // 超时检查：deposited 状态超过 ORDER_TIMEOUT_M 分钟 → expired
        if (!strcmp(g_order_status, "deposited") && (pile_time / 60) >= ORDER_TIMEOUT_M) {
            strncpy(g_order_status, "expired", sizeof(g_order_status) - 1);
            printf("[TIMEOUT] order=%s expired at %dm\n", g_order_id, pile_time / 60);
        }

        cJSON *root = cJSON_CreateObject();
        if (root != NULL) {
            cJSON *serv_arr = cJSON_AddArrayToObject(root, "services");
            cJSON *arr_item = cJSON_CreateObject();
            cJSON_AddStringToObject(arr_item, "service_id", "SmartFoodLocker");
            cJSON *pro_obj = cJSON_CreateObject();
            cJSON_AddItemToObject(arr_item, "properties", pro_obj);

            // ---- temperature（AHT30 传感器）----
            cJSON_AddStringToObject(pro_obj, "temperature", g_temperature);

            // ---- humidity（云平台可修改）----
            cJSON_AddStringToObject(pro_obj, "humidity", g_humidity);

            // 超声波距离（door 和 occupied 共用）
            float dist_cm = 0.0f;
            sscanf(distanceData, "%f", &dist_cm);

            // ---- door_status ----
            char door_str[10] = {0};
            if (g_door_override[0] != '\0') {
                sprintf(door_str, "%s", g_door_override);
            } else {
                sprintf(door_str, "%s", (dist_cm > 0.0f && dist_cm < 30.0f) ? "closed" : "open");
            }
            cJSON_AddStringToObject(pro_obj, "door_status", door_str);

            // ---- compartment_id ----
            cJSON_AddStringToObject(pro_obj, "compartment_id", g_compartment_id);

            // ---- occupied（超声波距离 < 30cm → 格口有外卖）----
            {
                const char *occ = (dist_cm > 0.0f && dist_cm < 30.0f) ? "1" : "0";
                cJSON_AddStringToObject(pro_obj, "occupied", occ);
            }

            // ---- order_id ----
            cJSON_AddStringToObject(pro_obj, "order_id", g_order_id);

            // ---- order_status ----
            cJSON_AddStringToObject(pro_obj, "order_status", g_order_status);

            // ---- code（存取餐码）----
            cJSON_AddStringToObject(pro_obj, "code", g_code);

            // ---- store_duration（存放时长，格式 XmYs，pile_time 单位=秒）----
            char duration_str[16] = {0};
            int mins = pile_time / 60;
            int secs = pile_time % 60;
            sprintf(duration_str, "%dm%ds", mins, secs);
            cJSON_AddStringToObject(pro_obj, "store_duration", duration_str);

            cJSON_AddItemToArray(serv_arr, arr_item);

            char *palyload_str = cJSON_PrintUnformatted(root);
            strcpy(payload, palyload_str);

            cJSON_free(palyload_str);
            cJSON_Delete(root);
        }

        message.qos = 0;
        message.retained = 0;
        message.payload = payload;
        message.payloadlen = strlen(payload);

        if ((rc = MQTTPublish(&client, PUBLISH_TOPIC, &message)) != 0) {
            printf("Return code from MQTT publish is %d\n", rc);
            goto reconnect;
        } else {
            printf("mqtt publish success:%s\n", payload);
        }

        // 等待/接收云平台命令
        MQTTYield(&client, 3000);
    }
}

/* ========== 入口函数 ========== */
void mqttDemoEntry(void)
{
    osThreadAttr_t attr;
    attr.name = "mqttDemoTask";
    attr.attr_bits = 0U;
    attr.cb_mem = NULL;
    attr.cb_size = 0U;
    attr.stack_mem = NULL;
    attr.stack_size = 0x1000;
    attr.priority = osPriorityNormal;

    if (osThreadNew(mqttDemoTask, NULL, &attr) == NULL) {
        printf("[mqttDemoEntry] Falied to create mqttDemoTask!\n");
    }
}

// 由 simple_entry.c 的 simple_init 调用，不重复注册
// APP_FEATURE_INIT(mqttDemoEntry);
