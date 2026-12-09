package com.example.skin_buddy

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.bluetooth.*
import android.bluetooth.le.*
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelUuid
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID
import java.util.concurrent.Executors
import kotlin.math.max

@SuppressLint("MissingPermission")
@Suppress("DEPRECATION")
class MainActivity : FlutterActivity() {
    private var bridge: MethodChannel? = null
    private val main = Handler(Looper.getMainLooper())
    private val photoWorker = Executors.newSingleThreadExecutor()
    private val photoState by lazy { getSharedPreferences("skin_buddy_photo_capture", MODE_PRIVATE) }
    private var photoReply: MethodChannel.Result? = null
    private var permissionReply: MethodChannel.Result? = null
    private val service = UUID.fromString("f4b00001-6f2a-4c3d-9a10-8b7c6d5e4f30")
    private val temperature = UUID.fromString("f4b00002-6f2a-4c3d-9a10-8b7c6d5e4f30")
    private val notificationDescriptor = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")
    private var scanner: BluetoothLeScanner? = null
    private var scan: ScanCallback? = null
    private val discovered = linkedMapOf<String, BluetoothDevice>()
    private var gatt: BluetoothGatt? = null
    private var subscribed = false
    private val adapter get() = getSystemService(BluetoothManager::class.java)?.adapter

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        bridge = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "skin_buddy/care_device")
        bridge?.setMethodCallHandler { call, result ->
            when (call.method) {
                "pickPhoto" -> {
                    val kind = call.argument<String>("kind")
                    if (kind != "food" && kind != "skin") result.error("KIND", "照片類型不符。", null)
                    else {
                        val owner = call.argument<String>("owner")
                        if (owner != null && !validPhotoOwner(owner)) result.error("OWNER", "帳號不符。", null)
                        else startPhoto(call.argument<Boolean>("camera") == true, kind, owner, result)
                    }
                }
                "recoveredPhoto" -> {
                    val owner = call.argument<String>("owner")
                    if (owner != null && !validPhotoOwner(owner)) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    val suffix = photoSuffix(owner)
                    val path = photoState.getString("recoveredPath$suffix", null)
                    val kind = photoState.getString("recoveredKind$suffix", null)
                    result.success(if (path == null || kind == null) null else mapOf("path" to path, "kind" to kind))
                }
                "clearRecoveredPhoto" -> {
                    val owner = call.argument<String>("owner")
                    if (owner == null || validPhotoOwner(owner)) {
                        val suffix = photoSuffix(owner)
                        if (photoState.getString("recoveredPath$suffix", null) == call.argument<String>("path"))
                            photoState.edit().remove("recoveredPath$suffix").remove("recoveredKind$suffix").commit()
                    }
                    result.success(null)
                }
                "bleScan" -> requestScan(result)
                "bleConnect" -> connect(call.argument<String>("id"), result)
                "bleStopScan" -> { stopScan(); result.success(null) }
                "bleDisconnect" -> { stopScan(); closeGatt(); result.success(null) }
                else -> result.notImplemented()
            }
        }
    }

    private fun validPhotoOwner(owner: String) = owner.matches(Regex("[A-Za-z0-9_-]{1,128}:[a-z0-9]{1,32}"))
    private fun photoSuffix(owner: String?) = if (owner == null) "" else ":family:$owner"

    private fun startPhoto(camera: Boolean, kind: String, owner: String?, result: MethodChannel.Result) {
        if (photoReply != null || photoState.contains("kind")) {
            result.error("BUSY", "已有照片處理中。", null)
            return
        }
        var temp: File? = null
        try {
            val intent = if (camera) {
                val dir = File(cacheDir, "care_camera").apply { mkdirs() }
                val file = File.createTempFile("capture_", ".jpg", dir)
                temp = file
                val uri = FileProvider.getUriForFile(this, "$packageName.care_camera", file)
                Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                    putExtra(MediaStore.EXTRA_OUTPUT, uri)
                    clipData = ClipData.newRawUri("photo", uri)
                    addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
            } else {
                Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "image/*"
                }
            }
            if (!photoState.edit().putString("camera", temp?.absolutePath).putString("kind", kind).putString("photoOwner", owner).commit())
                error("cannot save pending photo")
            photoReply = result
            startActivityForResult(intent, 8101)
        } catch (_: Exception) {
            photoReply = null
            photoState.edit().remove("camera").remove("kind").remove("photoOwner").commit()
            temp?.delete()
            result.error("PHOTO", "這部裝置無法開啟相機或相簿。", null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 8101) return
        val temp = photoState.getString("camera", null)?.let(::File)
        val kind = photoState.getString("kind", null)
        val owner = photoState.getString("photoOwner", null)
        photoState.edit().remove("camera").remove("kind").remove("photoOwner").commit()
        val reply = photoReply
        if (resultCode != Activity.RESULT_OK || kind == null) {
            photoReply = null
            temp?.delete()
            reply?.success(null)
            return
        }
        val source = temp?.let(Uri::fromFile) ?: data?.data
        photoWorker.execute {
            var file: File? = null
            try {
                requireNotNull(source)
                val bitmap = loadPhoto(source)
                val folder = if (owner != null && validPhotoOwner(owner)) {
                    File(filesDir, "skin_buddy_family_photos/${owner.substringBefore(':')}/${owner.substringAfter(':')}").apply { mkdirs() }
                } else {
                    File(filesDir, "care_photos").apply { mkdirs() }
                }
                file = File(folder, "${UUID.randomUUID()}.jpg")
                try {
                    file.outputStream().use { if (!bitmap.compress(Bitmap.CompressFormat.JPEG, 88, it)) error("encode") }
                } finally {
                    bitmap.recycle()
                }
                val path = file.absolutePath
                main.post {
                    photoReply = null
                    if (reply == null || isDestroyed) {
                        val suffix = photoSuffix(owner)
                        photoState.edit().putString("recoveredPath$suffix", path)
                            .putString("recoveredKind$suffix", kind).commit()
                        bridge?.invokeMethod("photoRecovered", null)
                    } else reply.success(path)
                }
            } catch (_: Exception) {
                file?.delete()
                main.post {
                    photoReply = null
                    reply?.error("PHOTO", "照片無法讀取或儲存，請改選另一張。", null)
                }
            } finally {
                temp?.delete()
            }
        }
    }

    private fun loadPhoto(uri: Uri): Bitmap {
        if (Build.VERSION.SDK_INT >= 28) {
            val source = if (uri.scheme == "file") ImageDecoder.createSource(File(requireNotNull(uri.path)))
                else ImageDecoder.createSource(contentResolver, uri)
            return ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                val width = info.size.width
                val height = info.size.height
                val factor = max(1.0, max(width, height) / 1600.0)
                decoder.setTargetSize(max(1, (width / factor).toInt()), max(1, (height / factor).toInt()))
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            }
        }
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, options) }
        require(options.outWidth > 0 && options.outHeight > 0)
        var sampling = 1
        while (max(options.outWidth, options.outHeight) / sampling > 1600) sampling *= 2
        options.inSampleSize = sampling
        options.inJustDecodeBounds = false
        return requireNotNull(contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, options) })
    }

    private fun blePermissions() = if (Build.VERSION.SDK_INT >= 31)
        arrayOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)
    else arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)

    private fun requestScan(result: MethodChannel.Result) {
        val missing = blePermissions().filter { checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
        if (missing.isEmpty()) startScan(result)
        else if (permissionReply != null) result.error("BUSY", "正在等待藍牙權限。", null)
        else {
            permissionReply = result
            requestPermissions(missing.toTypedArray(), 8102)
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 8102) return
        val reply = permissionReply ?: return
        permissionReply = null
        if (blePermissions().all { checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }) startScan(reply)
        else reply.error("PERMISSION", "請到手機設定允許附近裝置權限（舊版 Android 需位置權限）。", null)
    }

    private fun emit(method: String, value: Any?) {
        bridge?.invokeMethod(method, value)
    }

    private fun startScan(result: MethodChannel.Result) {
        stopScan()
        closeGatt()
        discovered.clear()
        try {
            val s = adapter?.bluetoothLeScanner
            if (s == null) {
                result.error("BLE", "請開啟藍牙，並使用支援 BLE 的實體 Android 手機。", null)
                return
            }
            val callback = object : ScanCallback() {
                override fun onScanResult(callbackType: Int, scanResult: ScanResult) {
                    main.post {
                        if (scan !== this) return@post
                        val device = scanResult.device
                        val address = device.address
                        if (discovered.size >= 20 && !discovered.containsKey(address)) return@post
                        discovered[address] = device
                        val name = scanResult.scanRecord?.deviceName ?: "SkinBuddy"
                        emit("bleFound", mapOf("id" to address, "name" to name))
                    }
                }
                override fun onScanFailed(errorCode: Int) {
                    main.post {
                        if (scan === this) {
                            stopScan()
                            emit("bleStatus", "搜尋失敗，請確認藍牙已開啟後重試。")
                        }
                    }
                }
            }
            scan = callback
            scanner = s
            s.startScan(listOf(ScanFilter.Builder().setServiceUuid(ParcelUuid(service)).build()),
                ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(), callback)
            main.postDelayed({
                if (scan === callback) {
                    stopScan()
                    emit("bleStatus", if (discovered.isEmpty()) "未找到裝置，請確認開發板已開機。" else "搜尋完成，請點選裝置。")
                }
            }, 12000)
            result.success(null)
        } catch (_: Exception) {
            stopScan()
            result.error("BLE", "無法搜尋藍牙裝置，請檢查手機權限及藍牙設定。", null)
        }
    }

    private fun stopScan() {
        val active = scan
        scan = null
        if (active != null) runCatching { scanner?.stopScan(active) }
        scanner = null
    }

    private fun connect(id: String?, result: MethodChannel.Result) {
        val device = discovered[id]
        if (device == null) {
            result.error("BLE", "請重新搜尋並選擇感測裝置。", null)
            return
        }
        stopScan()
        closeGatt()
        try {
            val connection = device.connectGatt(this, false, callbacks, BluetoothDevice.TRANSPORT_LE)
            gatt = connection
            main.postDelayed({
                if (gatt === connection && !subscribed) fail(connection, "連線逾時，請重新搜尋裝置。")
            }, 15000)
            result.success(null)
        } catch (_: Exception) {
            result.error("BLE", "無法連線，請檢查附近裝置權限。", null)
        }
    }

    private fun closeGatt() {
        val connection = gatt
        gatt = null
        subscribed = false
        if (connection != null) {
            runCatching { connection.disconnect() }
            runCatching { connection.close() }
        }
    }

    private fun fail(connection: BluetoothGatt, message: String) {
        if (gatt !== connection) return
        closeGatt()
        emit("bleStatus", message)
    }

    private val callbacks = object : BluetoothGattCallback() {
        override fun onConnectionStateChange(connection: BluetoothGatt, status: Int, newState: Int) {
            main.post {
                if (gatt !== connection) return@post
                if (status == BluetoothGatt.GATT_SUCCESS && newState == BluetoothProfile.STATE_CONNECTED) {
                    if (runCatching { connection.discoverServices() }.getOrDefault(false).not())
                        fail(connection, "無法讀取裝置服務，請重試。")
                } else if (status != BluetoothGatt.GATT_SUCCESS || newState == BluetoothProfile.STATE_DISCONNECTED) {
                    fail(connection, "藍牙已斷線，請重新搜尋並連線。")
                }
            }
        }

        override fun onServicesDiscovered(connection: BluetoothGatt, status: Int) {
            main.post {
                if (gatt !== connection) return@post
                val characteristic = connection.getService(service)?.getCharacteristic(temperature)
                val descriptor = characteristic?.getDescriptor(notificationDescriptor)
                if (status != BluetoothGatt.GATT_SUCCESS || characteristic == null || descriptor == null) {
                    fail(connection, "此裝置沒有相容的 Skin Buddy 溫度服務。")
                    return@post
                }
                val ok = runCatching {
                    if (!connection.setCharacteristicNotification(characteristic, true)) false
                    else if (Build.VERSION.SDK_INT >= 33)
                        connection.writeDescriptor(descriptor, BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE) == BluetoothStatusCodes.SUCCESS
                    else {
                        descriptor.value = BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
                        connection.writeDescriptor(descriptor)
                    }
                }.getOrDefault(false)
                if (!ok) fail(connection, "無法訂閱溫度資料，請重新連線。")
            }
        }

        override fun onDescriptorWrite(connection: BluetoothGatt, descriptor: BluetoothGattDescriptor, status: Int) {
            main.post {
                if (gatt !== connection || descriptor.uuid != notificationDescriptor) return@post
                if (status != BluetoothGatt.GATT_SUCCESS) fail(connection, "無法訂閱溫度資料，請重新連線。")
                else {
                    subscribed = true
                    emit("bleStatus", "已連線，等待感測資料…")
                }
            }
        }

        private fun receive(connection: BluetoothGatt, characteristic: BluetoothGattCharacteristic, bytes: ByteArray) {
            if (characteristic.uuid != temperature || bytes.size > 20) return
            val packet = bytes.toString(Charsets.UTF_8)
            main.post { if (gatt === connection && subscribed) emit("blePacket", packet) }
        }

        override fun onCharacteristicChanged(connection: BluetoothGatt, characteristic: BluetoothGattCharacteristic, value: ByteArray) =
            receive(connection, characteristic, value)

        override fun onCharacteristicChanged(connection: BluetoothGatt, characteristic: BluetoothGattCharacteristic) {
            if (Build.VERSION.SDK_INT < 33) characteristic.value?.let { receive(connection, characteristic, it) }
        }
    }

    override fun onDestroy() {
        bridge?.setMethodCallHandler(null)
        bridge = null
        closeGatt()
        stopScan()
        photoWorker.shutdown()
        super.onDestroy()
    }
}
