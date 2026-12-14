package com.example.abhi_ai

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Geocoder
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.util.Locale

class MainActivity : FlutterActivity() {
    private val channelName = "aira/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isUberAvailable" -> result.success(canResolve(uberAppIntent()))
                    "openUber" -> launchUber(null, result)
                    "isProviderAppAvailable" -> {
                        val provider = call.argument<String>("provider")
                        if (!isSupportedProvider(provider)) {
                            result.error(
                                "unsupported_provider",
                                "Unknown ride provider.",
                                null
                            )
                        } else {
                            result.success(findProviderActivity(provider!!) != null)
                        }
                    }
                    "openProviderApp" -> {
                        val provider = call.argument<String>("provider")
                        if (!isSupportedProvider(provider)) {
                            result.error(
                                "unsupported_provider",
                                "Unknown ride provider.",
                                null
                            )
                        } else {
                            launchProviderApp(provider!!, result)
                        }
                    }
                    "geocodeDestination" -> {
                        val address = call.argument<String>("address")?.trim()
                        if (address.isNullOrEmpty()) {
                            result.error(
                                "invalid_destination",
                                "Destination is required.",
                                null
                            )
                        } else {
                            geocodeDestination(address, result)
                        }
                    }
                    "launchUberRide" -> {
                        val destination = call.argument<String>("destination")?.trim()
                        if (destination.isNullOrEmpty()) {
                            result.error(
                                "invalid_destination",
                                "Destination is required.",
                                null
                            )
                        } else {
                            launchUber(destination, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun uberAppIntent() =
        Intent(Intent.ACTION_VIEW, Uri.parse("uber://riderequest"))

    private fun uberRideIntent(destination: String) =
        Intent(
            Intent.ACTION_VIEW,
            Uri.parse("uber://").buildUpon()
                .appendQueryParameter("action", "setPickup")
                .appendQueryParameter("pickup", "my_location")
                .appendQueryParameter("dropoff[formatted_address]", destination)
                .build()
        )

    private fun canResolve(intent: Intent): Boolean =
        packageManager.resolveActivity(intent, PackageManager.MATCH_DEFAULT_ONLY) != null

    private fun isSupportedProvider(provider: String?) =
        provider != null && provider in setOf("uber", "rapido", "ola")

    private fun findProviderActivity(provider: String) =
        packageManager.queryIntentActivities(
            Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER),
            0
        ).firstOrNull { resolveInfo ->
            resolveInfo.loadLabel(packageManager).toString()
                .contains(provider, ignoreCase = true)
        }

    private fun launchProviderApp(provider: String, result: MethodChannel.Result) {
        val activity = findProviderActivity(provider)
        if (activity == null) {
            result.error("provider_not_installed", "$provider is not installed.", null)
            return
        }

        val appIntent = Intent(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .setClassName(
                activity.activityInfo.packageName,
                activity.activityInfo.name
            )
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

        try {
            startActivity(appIntent)
            result.success(null)
        } catch (error: ActivityNotFoundException) {
            result.error("provider_not_installed", "$provider could not be opened.", null)
        }
    }

    private fun geocodeDestination(
        address: String,
        result: MethodChannel.Result
    ) {
        if (!Geocoder.isPresent()) {
            result.error("geocoder_unavailable", "No Android geocoder is available.", null)
            return
        }

        val geocoder = Geocoder(this, Locale.getDefault())
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                geocoder.getFromLocationName(address, 1) { results ->
                    val location = results.firstOrNull()
                    runOnUiThread {
                        if (location == null) {
                            result.error(
                                "destination_not_found",
                                "Could not resolve the destination.",
                                null
                            )
                        } else {
                            result.success(
                                mapOf(
                                    "latitude" to location.latitude,
                                    "longitude" to location.longitude
                                )
                            )
                        }
                    }
                }
            } else {
                @Suppress("DEPRECATION")
                val location = geocoder.getFromLocationName(address, 1)?.firstOrNull()
                if (location == null) {
                    result.error(
                        "destination_not_found",
                        "Could not resolve the destination.",
                        null
                    )
                } else {
                    result.success(
                        mapOf(
                            "latitude" to location.latitude,
                            "longitude" to location.longitude
                        )
                    )
                }
            }
        } catch (error: IOException) {
            result.error(
                "geocoding_failed",
                "Could not resolve the destination.",
                error.message
            )
        }
    }

    private fun launchUber(destination: String?, result: MethodChannel.Result) {
        val intent = if (destination == null) {
            uberAppIntent()
        } else {
            uberRideIntent(destination)
        }

        if (!canResolve(intent)) {
            result.error(
                "provider_not_installed",
                "Uber is not installed or cannot handle ride links.",
                null
            )
            return
        }

        try {
            startActivity(intent)
            result.success(null)
        } catch (error: ActivityNotFoundException) {
            result.error(
                "provider_not_installed",
                "Uber is not installed or cannot handle ride links.",
                null
            )
        }
    }
}
