package id.or.tamjid.mobile

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    companion object {
        private const val COMPASS_CHANNEL = "id.or.tamjid.mobile/compass"
        private const val LOCATION_CHANNEL = "id.or.tamjid.mobile/location"
        private const val LOCATION_PERMISSION_REQUEST_CODE = 1042
    }

    private var pendingLocationResult: MethodChannel.Result? = null
    private var sensorManager: SensorManager? = null
    private var compassListener: SensorEventListener? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, COMPASS_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    if (events == null) return
                    startCompassUpdates(events)
                }

                override fun onCancel(arguments: Any?) {
                    stopCompassUpdates()
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LOCATION_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCurrentLocation" -> handleGetCurrentLocation(result)
                    "isCompassAvailable" -> {
                        val manager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
                        val hasRotation = manager?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) != null
                        val hasAccel = manager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) != null
                        val hasMag = manager?.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD) != null
                        result.success(hasRotation || (hasAccel && hasMag))
                    }
                    "openExternalUrl" -> {
                        val url = call.argument<String>("url")
                        if (url.isNullOrBlank()) {
                            result.error("INVALID_URL", "URL peta tidak valid.", null)
                        } else {
                            try {
                                val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error(
                                    "OPEN_URL_FAILED",
                                    e.message ?: "Tidak dapat membuka aplikasi peta.",
                                    null
                                )
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun startCompassUpdates(events: EventChannel.EventSink) {
        stopCompassUpdates()
        val manager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        if (manager == null) {
            events.success(mapOf("heading" to null, "accuracy" to 0, "available" to false))
            return
        }
        sensorManager = manager

        val rotationSensor = manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val accelSensor = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val magSensor = manager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

        if (rotationSensor == null && (accelSensor == null || magSensor == null)) {
            events.success(mapOf("heading" to null, "accuracy" to 0, "available" to false))
            return
        }

        val listener = object : SensorEventListener {
            private val rotationMatrix = FloatArray(9)
            private val orientation = FloatArray(3)
            private val lastAccel = FloatArray(3)
            private val lastMag = FloatArray(3)
            private var hasAccel = false
            private var hasMag = false
            private var currentAccuracy = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM
            private var hasSmoothed = false
            private var smoothSin = 0.0
            private var smoothCos = 0.0
            private var lastEmitTimeMs = 0L

            override fun onSensorChanged(event: SensorEvent) {
                val azimuthDeg: Double? = when (event.sensor.type) {
                    Sensor.TYPE_ROTATION_VECTOR -> {
                        SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                        SensorManager.getOrientation(rotationMatrix, orientation)
                        Math.toDegrees(orientation[0].toDouble())
                    }
                    Sensor.TYPE_ACCELEROMETER -> {
                        System.arraycopy(event.values, 0, lastAccel, 0, 3)
                        hasAccel = true
                        if (hasMag && SensorManager.getRotationMatrix(rotationMatrix, null, lastAccel, lastMag)) {
                            SensorManager.getOrientation(rotationMatrix, orientation)
                            Math.toDegrees(orientation[0].toDouble())
                        } else {
                            null
                        }
                    }
                    Sensor.TYPE_MAGNETIC_FIELD -> {
                        System.arraycopy(event.values, 0, lastMag, 0, 3)
                        hasMag = true
                        if (hasAccel && SensorManager.getRotationMatrix(rotationMatrix, null, lastAccel, lastMag)) {
                            SensorManager.getOrientation(rotationMatrix, orientation)
                            Math.toDegrees(orientation[0].toDouble())
                        } else {
                            null
                        }
                    }
                    else -> null
                }

                if (azimuthDeg == null) return

                val rad = Math.toRadians(azimuthDeg)
                if (!hasSmoothed) {
                    smoothSin = sin(rad)
                    smoothCos = cos(rad)
                    hasSmoothed = true
                } else {
                    smoothSin = smoothSin * 0.82 + sin(rad) * 0.18
                    smoothCos = smoothCos * 0.82 + cos(rad) * 0.18
                }

                val now = System.currentTimeMillis()
                if (now - lastEmitTimeMs < 40L) return
                lastEmitTimeMs = now

                val heading = (Math.toDegrees(atan2(smoothSin, smoothCos)) + 360.0) % 360.0
                events.success(
                    mapOf(
                        "heading" to heading,
                        "accuracy" to currentAccuracy,
                        "available" to true
                    )
                )
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
                if (sensor?.type == Sensor.TYPE_MAGNETIC_FIELD ||
                    sensor?.type == Sensor.TYPE_ROTATION_VECTOR
                ) {
                    currentAccuracy = accuracy
                }
            }
        }

        compassListener = listener
        if (rotationSensor != null) {
            manager.registerListener(listener, rotationSensor, SensorManager.SENSOR_DELAY_UI)
        } else {
            manager.registerListener(listener, accelSensor, SensorManager.SENSOR_DELAY_UI)
            manager.registerListener(listener, magSensor, SensorManager.SENSOR_DELAY_UI)
        }
    }

    private fun stopCompassUpdates() {
        val listener = compassListener
        if (listener != null) {
            sensorManager?.unregisterListener(listener)
        }
        compassListener = null
    }

    private fun hasLocationPermission(): Boolean {
        val fine = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        val coarse = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    private fun handleGetCurrentLocation(result: MethodChannel.Result) {
        if (hasLocationPermission()) {
            fetchLastOrCurrentLocation(result)
            return
        }

        pendingLocationResult?.error(
            "CANCELLED",
            "Permintaan lokasi sebelumnya dibatalkan.",
            null
        )
        pendingLocationResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION
            ),
            LOCATION_PERMISSION_REQUEST_CODE
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == LOCATION_PERMISSION_REQUEST_CODE) {
            val result = pendingLocationResult
            pendingLocationResult = null
            if (result != null) {
                val granted = grantResults.any { it == PackageManager.PERMISSION_GRANTED }
                if (granted) {
                    fetchLastOrCurrentLocation(result)
                } else {
                    result.error(
                        "PERMISSION_DENIED",
                        "Izin akses lokasi ditolak. Silakan aktifkan izin lokasi atau pilih kota secara manual.",
                        null
                    )
                }
            }
        }
    }

    @SuppressLint("MissingPermission")
    private fun fetchLastOrCurrentLocation(result: MethodChannel.Result) {
        val lm = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (lm == null) {
            result.error("NO_SERVICE", "Layanan lokasi perangkat tidak tersedia.", null)
            return
        }

        var bestLast: Location? = null
        val providers = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
            LocationManager.PASSIVE_PROVIDER
        )
        for (p in providers) {
            try {
                val candidate = lm.getLastKnownLocation(p)
                if (candidate != null && (bestLast == null || candidate.time > bestLast.time)) {
                    bestLast = candidate
                }
            } catch (_: SecurityException) {
            } catch (_: IllegalArgumentException) {
            }
        }

        val now = System.currentTimeMillis()
        if (bestLast != null && now - bestLast.time <= 10 * 60 * 1000L) {
            result.success(mapOf("lat" to bestLast.latitude, "lng" to bestLast.longitude))
            return
        }

        val activeProvider = when {
            lm.isProviderEnabled(LocationManager.GPS_PROVIDER) -> LocationManager.GPS_PROVIDER
            lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) -> LocationManager.NETWORK_PROVIDER
            else -> null
        }

        if (activeProvider == null) {
            if (bestLast != null) {
                result.success(mapOf("lat" to bestLast.latitude, "lng" to bestLast.longitude))
            } else {
                result.error(
                    "LOCATION_DISABLED",
                    "GPS/Lokasi perangkat belum aktif. Silakan aktifkan GPS atau pilih kota secara manual.",
                    null
                )
            }
            return
        }

        val responded = AtomicBoolean(false)
        val mainHandler = Handler(Looper.getMainLooper())
        var legacyListener: LocationListener? = null

        val timeoutRunnable = Runnable {
            if (responded.compareAndSet(false, true)) {
                legacyListener?.let {
                    try {
                        lm.removeUpdates(it)
                    } catch (_: Exception) {
                    }
                }
                if (bestLast != null) {
                    result.success(mapOf("lat" to bestLast.latitude, "lng" to bestLast.longitude))
                } else {
                    result.error(
                        "TIMEOUT",
                        "Waktu pencarian GPS habis. Silakan coba lagi atau pilih kota secara manual.",
                        null
                    )
                }
            }
        }
        mainHandler.postDelayed(timeoutRunnable, 10000L)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            try {
                lm.getCurrentLocation(activeProvider, null, mainExecutor) { loc ->
                    mainHandler.removeCallbacks(timeoutRunnable)
                    if (responded.compareAndSet(false, true)) {
                        val finalLoc = loc ?: bestLast
                        if (finalLoc != null) {
                            result.success(
                                mapOf("lat" to finalLoc.latitude, "lng" to finalLoc.longitude)
                            )
                        } else {
                            result.error(
                                "NO_LOCATION",
                                "Gagal mendapatkan koordinat GPS saat ini.",
                                null
                            )
                        }
                    }
                }
            } catch (e: Exception) {
                mainHandler.removeCallbacks(timeoutRunnable)
                if (responded.compareAndSet(false, true)) {
                    if (bestLast != null) {
                        result.success(mapOf("lat" to bestLast.latitude, "lng" to bestLast.longitude))
                    } else {
                        result.error("LOCATION_ERROR", e.message ?: "Gagal membaca lokasi.", null)
                    }
                }
            }
        } else {
            val listener = object : LocationListener {
                override fun onLocationChanged(loc: Location) {
                    mainHandler.removeCallbacks(timeoutRunnable)
                    if (responded.compareAndSet(false, true)) {
                        result.success(mapOf("lat" to loc.latitude, "lng" to loc.longitude))
                    }
                }

                @Deprecated("Deprecated in Java")
                override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
                override fun onProviderEnabled(provider: String) {}
                override fun onProviderDisabled(provider: String) {}
            }
            legacyListener = listener
            try {
                @Suppress("DEPRECATION")
                lm.requestSingleUpdate(activeProvider, listener, Looper.getMainLooper())
            } catch (e: Exception) {
                mainHandler.removeCallbacks(timeoutRunnable)
                if (responded.compareAndSet(false, true)) {
                    if (bestLast != null) {
                        result.success(mapOf("lat" to bestLast.latitude, "lng" to bestLast.longitude))
                    } else {
                        result.error("LOCATION_ERROR", e.message ?: "Gagal membaca lokasi.", null)
                    }
                }
            }
        }
    }

    override fun onDestroy() {
        stopCompassUpdates()
        super.onDestroy()
    }
}
