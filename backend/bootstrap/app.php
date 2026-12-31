<?php

use App\Console\PublishTaskEvents;
use App\Http\Middleware\ActiveAccount;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

$application = Application::configure(basePath: dirname(__DIR__))
    ->withRouting(api: __DIR__.'/../routes/api.php')
    ->withCommands([PublishTaskEvents::class])
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias(['active.account' => ActiveAccount::class]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request, Throwable $exception) => $request->is('api/*') || $request->expectsJson()
        );
    })
    ->create();

if (PHP_OS_FAMILY === 'Windows') {
    $application->addAbsoluteCachePathPrefix(substr(sys_get_temp_dir(), 0, 2));
}

return $application;
