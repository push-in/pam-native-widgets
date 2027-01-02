<?php

declare(strict_types=1);

// Contract tests for pushinbr/pam-native-widgets. In CI: `php -d auto_prepend_file=vendor/autoload.php
// tests/run.php`; locally, PAM_NATIVE_SRC may point at the framework sources instead.

$roots = ['Pam\\Native\\Widgets\\' => dirname(__DIR__).'/src/'];
foreach (array_filter([getenv('PAM_NATIVE_SRC') ?: null, dirname(__DIR__, 2).'/pam-native/packages/native/src']) as $candidate) {
    if (is_dir($candidate)) {
        $roots['Pam\\Native\\'] = rtrim($candidate, '/').'/';
        break;
    }
}
spl_autoload_register(static function (string $class) use ($roots): void {
    foreach ($roots as $prefix => $root) {
        if (str_starts_with($class, $prefix)) {
            $file = $root.str_replace('\\', '/', substr($class, strlen($prefix))).'.php';
            if (is_file($file)) {
                require $file;
            }

            return;
        }
    }
});

use Pam\Native\Internal\Wire;
use Pam\Native\ModuleResultStatus;
use Pam\Native\Modules\NativeModules;
use Pam\Native\Modules\NativeModuleTransport;
use Pam\Native\Widgets\WidgetContent;
use Pam\Native\Widgets\Widgets;

$contractFailures = 0;
$contractCount = 0;
$check = static function (string $name, bool $passed) use (&$contractFailures, &$contractCount): void {
    ++$contractCount;
    if (!$passed) {
        ++$contractFailures;
    }
    echo ($passed ? 'PASS ' : 'FAIL ').$name."\n";
};
$rejects = static function (Closure $body): bool {
    try {
        $body();
    } catch (InvalidArgumentException) {
        return true;
    }

    return false;
};

$check('widget content is bounded', $rejects(static fn () => new WidgetContent(str_repeat('x', 129))));
$check('a deep link needs a scheme', $rejects(static fn () => new WidgetContent('t', deepLink: 'account')));

/** Records what Widgets::update() sends to the native module, as the host receives it. */
$transport = new class implements NativeModuleTransport {
    /** @var list<array{string, string, array<string, string|int|float|bool>}> */
    public array $calls = [];

    public function invoke(int $requestId, string $module, string $method, string $payload, Closure $complete): void
    {
        $this->calls[] = [$module, $method, Wire::decodeMap($payload)];
        $complete(ModuleResultStatus::Success, Wire::map([]));
    }
};
NativeModules::useTransport($transport);
try {
    $widgets = new Widgets();
    $updated = [];
    $done = static function (bool $ok, ?string $error) use (&$updated): void {
        $updated[] = $ok;
    };
    $widgets->update('account-summary', new WidgetContent('Available balance', 'Updated just now', '$1,284.00', 'myapp://account'), $done);
    $widgets->update('orders', new WidgetContent('Open orders', 'Today', '7', 'myapp://orders'), $done);

    $check('each update reaches the widgets module', array_map(static fn (array $c): string => $c[0].'.'.$c[1], $transport->calls) === ['widgets.update', 'widgets.update']);
    $check('each update carries its own identifier', array_column(array_column($transport->calls, 2), 'identifier') === ['account-summary', 'orders']);
    [, , $second] = $transport->calls[1];
    $check('the content travels with its identifier', $second['title'] === 'Open orders' && $second['value'] === '7' && $second['deepLink'] === 'myapp://orders' && is_int($second['updatedAtMillis']));
    $check('the callback reports success', $updated === [true, true]);

    $before = count($transport->calls);
    foreach (['', '-leading', "trailing\n", 'with space', str_repeat('a', 65)] as $identifier) {
        $check('identifier '.json_encode($identifier).' is refused before the native call', $rejects(static fn () => $widgets->update($identifier, new WidgetContent('t'), $done)));
    }
    $check('a refused identifier sends nothing', count($transport->calls) === $before);
} finally {
    NativeModules::useTransport(null);
}

$contractFailures += (require __DIR__.'/privacy-manifests.php') === 0 ? 0 : 1;
echo "widgets contracts: {$contractCount} checks, {$contractFailures} failures\n";
exit($contractFailures === 0 ? 0 : 1);
