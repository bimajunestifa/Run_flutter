<?php

$filename = 'coTaRun-1.0.12-android-arm64.apk';
$path = __DIR__ . DIRECTORY_SEPARATOR . $filename;
$file = @fopen($path, 'rb');

if ($file === false) {
    http_response_code(404);
    exit('APK tidak tersedia.');
}

header('Content-Type: application/vnd.android.package-archive');
header('Content-Disposition: attachment; filename="' . $filename . '"');
header('Content-Length: ' . fstat($file)['size']);
header('X-Content-Type-Options: nosniff');

if ($_SERVER['REQUEST_METHOD'] !== 'HEAD') {
    fpassthru($file);
}
fclose($file);
