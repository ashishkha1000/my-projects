package com.healthapp.healthapp

import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Exposes the hardware step counter (TYPE_STEP_COUNTER) to Flutter:
 *  - MethodChannel "healthapp/steps_method": isAvailable / hasPermission / requestPermission
 *  - EventChannel  "healthapp/steps": cumulative steps since device boot
 */
class MainActivity : FlutterActivity() {
    private val activityPermission = "android.permission.ACTIVITY_RECOGNITION"
    private val permissionRequestCode = 4021
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var sensorManager: SensorManager? = null
    private var listener: SensorEventListener? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, "healthapp/steps_method").setMethodCallHandler { call, result ->
            when (call.method) {
                "isAvailable" -> result.success(stepSensor() != null)
                "hasPermission" -> result.success(hasPermission())
                "requestPermission" -> {
                    if (hasPermission()) {
                        result.success(true)
                    } else {
                        pendingPermissionResult?.success(false)
                        pendingPermissionResult = result
                        requestPermissions(arrayOf(activityPermission), permissionRequestCode)
                    }
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, "healthapp/steps").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                val sensor = stepSensor()
                if (sensor == null) {
                    events.error("NO_SENSOR", "Step counter not available", null)
                    return
                }
                listener = object : SensorEventListener {
                    override fun onSensorChanged(event: SensorEvent) {
                        events.success(event.values[0].toInt())
                    }

                    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
                }
                sensorManager?.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_UI)
            }

            override fun onCancel(arguments: Any?) {
                listener?.let { sensorManager?.unregisterListener(it) }
                listener = null
            }
        })
    }

    private fun stepSensor(): Sensor? = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)

    private fun hasPermission(): Boolean {
        // Runtime permission only exists on Android 10 (API 29) and later.
        if (Build.VERSION.SDK_INT < 29) return true
        return checkSelfPermission(activityPermission) == PackageManager.PERMISSION_GRANTED
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionRequestCode) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    override fun onDestroy() {
        listener?.let { sensorManager?.unregisterListener(it) }
        super.onDestroy()
    }
}
