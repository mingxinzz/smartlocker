#ifndef __CHARGING_PILE_H
#define __CHARGING_PILE_H

// 传感器变量
extern int adc_key;
extern char distanceData[15];
extern int pile_time;
extern char plateNumber[20];
extern int nearlinkStatus;

// 外卖柜共享变量（定义在 mqtt_demo.c）
extern char g_temperature[10];
extern char g_humidity[10];
extern char g_compartment_id[10];
extern char g_order_id[30];
extern char g_order_status[20];
extern char g_door_override[10];
extern char g_code[10];

#endif 