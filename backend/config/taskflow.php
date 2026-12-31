<?php

return [
    'demo_password' => env('TASKFLOW_DEMO_PASSWORD'),
    'mqtt' => [
        'host' => env('MQTT_HOST'),
        'port' => (int) env('MQTT_PORT', 8883),
        'tls' => (bool) env('MQTT_TLS', true),
        'username' => env('MQTT_USERNAME'),
        'password' => env('MQTT_PASSWORD'),
    ],
];
