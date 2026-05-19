package com.example.campus_cart

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import androidx.core.content.FileProvider
import java.io.File

class MainActivity : FlutterActivity() {
	private val whatsappChannelName = "campus_cart/whatsapp_share"

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)

		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, whatsappChannelName)
			.setMethodCallHandler { call, result ->
				if (call.method != "shareToWhatsApp") {
					result.notImplemented()
					return@setMethodCallHandler
				}

				val phone = call.argument<String>("phone")?.trim().orEmpty()
				val message = call.argument<String>("message")?.trim().orEmpty()
				val imagePaths = call.argument<List<String>>("imagePaths") ?: emptyList()

				if (phone.isEmpty() || imagePaths.isEmpty()) {
					result.success(false)
					return@setMethodCallHandler
				}

				try {
					val imageUris = ArrayList<Uri>()
					for (path in imagePaths) {
						val file = File(path)
						if (!file.exists()) continue
						imageUris.add(
							FileProvider.getUriForFile(
								this,
								"com.example.campus_cart.fileprovider",
								file,
							),
						)
					}

					if (imageUris.isEmpty()) {
						result.success(false)
						return@setMethodCallHandler
					}

					val intent = Intent(Intent.ACTION_SEND_MULTIPLE).apply {
						type = "image/*"
						setPackage("com.whatsapp")
						putParcelableArrayListExtra(Intent.EXTRA_STREAM, imageUris)
						putExtra(Intent.EXTRA_TEXT, message)
						putExtra("jid", "$phone@s.whatsapp.net")
						addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
					}

					try {
						startActivity(intent)
						result.success(true)
					} catch (_: ActivityNotFoundException) {
						result.success(false)
					}
				} catch (_: Exception) {
					result.success(false)
				}
			}
	}
}
