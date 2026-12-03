package com.moozhayil.moozhayil

import android.Manifest
import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.location.Geocoder
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import com.google.android.gms.auth.api.phone.SmsRetriever
import com.google.android.gms.common.api.CommonStatusCodes
import com.google.android.gms.common.api.Status
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/**
 * Hosts two small platform channels (no extra Flutter plugins needed):
 *
 *  - `moozhayil/sms_consent`: Android SMS User Consent API. Shows the system
 *    "Allow Moozhayil to read this message?" sheet for the incoming OTP SMS and
 *    returns the 6-digit code, so the customer never has to copy/paste it.
 *  - `moozhayil/location`: one-shot GPS fix + reverse geocode (framework
 *    LocationManager/Geocoder) for "Use my current location" in addresses.
 */
class MainActivity : FlutterActivity() {
    private var smsResult: MethodChannel.Result? = null
    private var smsReceiver: BroadcastReceiver? = null

    private var locationResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, SMS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> startSmsConsent(result)
                "stop" -> {
                    stopSmsConsent()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, LOCATION_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "currentAddress" -> requestCurrentAddress(result)
                else -> result.notImplemented()
            }
        }
    }

    // ── SMS User Consent ────────────────────────────────────────────────────

    private fun startSmsConsent(result: MethodChannel.Result) {
        stopSmsConsent()
        smsResult = result
        SmsRetriever.getClient(this).startSmsUserConsent(null)
            .addOnFailureListener { finishSms(null) }

        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.action != SmsRetriever.SMS_RETRIEVED_ACTION) return
                val extras = intent.extras ?: return
                @Suppress("DEPRECATION")
                val status = extras.get(SmsRetriever.EXTRA_STATUS) as? Status ?: return
                when (status.statusCode) {
                    CommonStatusCodes.SUCCESS -> {
                        @Suppress("DEPRECATION")
                        val consentIntent =
                            extras.getParcelable<Intent>(SmsRetriever.EXTRA_CONSENT_INTENT)
                        if (consentIntent == null) {
                            finishSms(null)
                            return
                        }
                        try {
                            startActivityForResult(consentIntent, SMS_CONSENT_REQUEST)
                        } catch (_: Exception) {
                            finishSms(null)
                        }
                    }
                    CommonStatusCodes.TIMEOUT -> finishSms(null)
                }
            }
        }
        smsReceiver = receiver
        val filter = IntentFilter(SmsRetriever.SMS_RETRIEVED_ACTION)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(
                receiver,
                filter,
                SmsRetriever.SEND_PERMISSION,
                null,
                Context.RECEIVER_EXPORTED,
            )
        } else {
            registerReceiver(receiver, filter, SmsRetriever.SEND_PERMISSION, null)
        }
    }

    private fun stopSmsConsent() {
        smsReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: Exception) {
            }
        }
        smsReceiver = null
        smsResult?.success(null)
        smsResult = null
    }

    private fun finishSms(code: String?) {
        val pending = smsResult
        smsResult = null
        smsReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: Exception) {
            }
        }
        smsReceiver = null
        pending?.success(code)
    }

    @Deprecated("Uses the platform activity-result callback.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != SMS_CONSENT_REQUEST) return
        if (resultCode == Activity.RESULT_OK && data != null) {
            val message = data.getStringExtra(SmsRetriever.EXTRA_SMS_MESSAGE) ?: ""
            val match = Regex("(?<!\\d)(\\d{6})(?!\\d)").find(message)
            finishSms(match?.groupValues?.get(1))
        } else {
            finishSms(null)
        }
    }

    // ── Location + reverse geocode ─────────────────────────────────────────

    private fun hasLocationPermission(): Boolean =
        checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED ||
            checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED

    private fun requestCurrentAddress(result: MethodChannel.Result) {
        locationResult?.error("CANCELLED", "Superseded by a new request", null)
        locationResult = result
        if (hasLocationPermission()) {
            fetchLocation()
        } else {
            requestPermissions(
                arrayOf(
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION,
                ),
                LOCATION_PERMISSION_REQUEST,
            )
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != LOCATION_PERMISSION_REQUEST) return
        if (grantResults.any { it == PackageManager.PERMISSION_GRANTED }) {
            fetchLocation()
        } else {
            finishLocationError("PERMISSION_DENIED", "Location permission denied")
        }
    }

    @Suppress("MissingPermission")
    private fun fetchLocation() {
        val manager = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (manager == null) {
            finishLocationError("UNAVAILABLE", "Location services unavailable")
            return
        }
        val providers = listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)
            .filter { manager.isProviderEnabled(it) }
        if (providers.isEmpty()) {
            finishLocationError("DISABLED", "Turn on location services and try again")
            return
        }

        val recent = providers
            .mapNotNull { manager.getLastKnownLocation(it) }
            .filter { System.currentTimeMillis() - it.time < 2 * 60 * 1000 }
            .maxByOrNull { it.time }
        if (recent != null) {
            geocode(recent)
            return
        }

        val handler = Handler(Looper.getMainLooper())
        var delivered = false
        val listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                if (delivered) return
                delivered = true
                manager.removeUpdates(this)
                geocode(location)
            }

            @Deprecated("Required on older API levels")
            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
            override fun onProviderEnabled(provider: String) {}
            override fun onProviderDisabled(provider: String) {}
        }
        providers.forEach { manager.requestLocationUpdates(it, 0L, 0f, listener, Looper.getMainLooper()) }
        handler.postDelayed({
            if (!delivered) {
                delivered = true
                manager.removeUpdates(listener)
                val fallback = providers.mapNotNull { manager.getLastKnownLocation(it) }
                    .maxByOrNull { it.time }
                if (fallback != null) {
                    geocode(fallback)
                } else {
                    finishLocationError("TIMEOUT", "Could not get your location")
                }
            }
        }, 15_000L)
    }

    private fun geocode(location: Location) {
        Thread {
            val data = hashMapOf<String, Any?>(
                "latitude" to location.latitude,
                "longitude" to location.longitude,
            )
            try {
                if (Geocoder.isPresent()) {
                    @Suppress("DEPRECATION")
                    val address = Geocoder(this, Locale("en", "IN"))
                        .getFromLocation(location.latitude, location.longitude, 1)
                        ?.firstOrNull()
                    if (address != null) {
                        data["postalCode"] = address.postalCode
                        data["locality"] = address.locality
                        data["subLocality"] = address.subLocality
                        data["subAdminArea"] = address.subAdminArea
                        data["adminArea"] = address.adminArea
                        data["thoroughfare"] = address.thoroughfare
                        data["subThoroughfare"] = address.subThoroughfare
                        data["featureName"] = address.featureName
                    }
                }
            } catch (_: Exception) {
                // Coordinates are still returned; Dart falls back to manual entry.
            }
            runOnUiThread {
                val pending = locationResult
                locationResult = null
                pending?.success(data)
            }
        }.start()
    }

    private fun finishLocationError(code: String, message: String) {
        val pending = locationResult
        locationResult = null
        pending?.error(code, message, null)
    }

    override fun onDestroy() {
        stopSmsConsent()
        super.onDestroy()
    }

    companion object {
        private const val SMS_CHANNEL = "moozhayil/sms_consent"
        private const val LOCATION_CHANNEL = "moozhayil/location"
        private const val SMS_CONSENT_REQUEST = 4101
        private const val LOCATION_PERMISSION_REQUEST = 4102
    }
}
