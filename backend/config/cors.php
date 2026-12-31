<?php

return [
    'paths' => ['api/*'],
    'allowed_methods' => ['*'],
    'allowed_origins' => array_values(array_filter(array_map(
        'trim',
        explode(',', env('TASKFLOW_FRONTEND_ORIGINS', 'http://localhost:3000,http://localhost:8080'))
    ))),
    'allowed_origins_patterns' => [],
    'allowed_headers' => ['Accept', 'Authorization', 'Content-Type', 'X-Empresa-Id'],
    'exposed_headers' => [],
    'max_age' => 0,
    'supports_credentials' => false,
];
