import CoreLocation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MoozhayilLocation") {
      LocationChannel.register(with: registrar)
    }
  }
}

/// `moozhayil/location` — one-shot location + reverse geocode for
/// "Use my current location" on the address form. Mirrors the Android
/// implementation in MainActivity.kt (same keys in the result map).
final class LocationChannel: NSObject, CLLocationManagerDelegate {
  private let manager = CLLocationManager()
  private var pending: FlutterResult?

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = LocationChannel()
    let channel = FlutterMethodChannel(
      name: "moozhayil/location",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "currentAddress" {
        instance.start(result)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    // Keep the instance alive for the lifetime of the engine.
    LocationChannel.retained = instance
  }

  private static var retained: LocationChannel?

  override init() {
    super.init()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
  }

  private func start(_ result: @escaping FlutterResult) {
    pending?(FlutterError(code: "CANCELLED", message: "Superseded", details: nil))
    pending = result
    switch currentStatus {
    case .notDetermined:
      manager.requestWhenInUseAuthorization()
    case .denied, .restricted:
      finish(error: "PERMISSION_DENIED", message: "Location permission denied")
    default:
      manager.requestLocation()
    }
  }

  private var currentStatus: CLAuthorizationStatus {
    if #available(iOS 14.0, *) {
      return manager.authorizationStatus
    }
    return CLLocationManager.authorizationStatus()
  }

  // Pre-iOS 14 callback; iOS 14+ still calls it when the newer one is absent.
  func locationManager(
    _ manager: CLLocationManager,
    didChangeAuthorization status: CLAuthorizationStatus
  ) {
    guard pending != nil else { return }
    switch status {
    case .authorizedAlways, .authorizedWhenInUse:
      manager.requestLocation()
    case .denied, .restricted:
      finish(error: "PERMISSION_DENIED", message: "Location permission denied")
    default:
      break
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let location = locations.last else { return }
    var data: [String: Any?] = [
      "latitude": location.coordinate.latitude,
      "longitude": location.coordinate.longitude,
    ]
    CLGeocoder().reverseGeocodeLocation(location) { [weak self] placemarks, _ in
      if let place = placemarks?.first {
        data["postalCode"] = place.postalCode
        data["locality"] = place.locality
        data["subLocality"] = place.subLocality
        data["subAdminArea"] = place.subAdministrativeArea
        data["adminArea"] = place.administrativeArea
        data["thoroughfare"] = place.thoroughfare
        data["subThoroughfare"] = place.subThoroughfare
        data["featureName"] = place.name
      }
      self?.pending?(data)
      self?.pending = nil
    }
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    finish(error: "UNAVAILABLE", message: error.localizedDescription)
  }

  private func finish(error code: String, message: String) {
    pending?(FlutterError(code: code, message: message, details: nil))
    pending = nil
  }
}
