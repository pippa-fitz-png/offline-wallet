import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';

// FFI signatures
typedef GenerateWalletC = Pointer<Utf8> Function();
typedef GenerateWalletDart = Pointer<Utf8> Function();

typedef RestoreWalletC = Pointer<Utf8> Function(Pointer<Utf8> input_seed);
typedef RestoreWalletDart = Pointer<Utf8> Function(Pointer<Utf8> input_seed);

typedef FreeStringC = Void Function(Pointer<Utf8> ptr);
typedef FreeStringDart = void Function(Pointer<Utf8> ptr);

typedef ValidateAddressC = Pointer<Utf8> Function(Pointer<Utf8> address);
typedef ValidateAddressDart = Pointer<Utf8> Function(Pointer<Utf8> address);

class WalletPayload {
  const WalletPayload({
    required this.address,
    required this.seeds,
    required this.spendPub,
    required this.viewPub,
    required this.privateSpendKey,
    required this.privateViewKey,
  });

  final String address;
  final String seeds;
  final String spendPub;
  final String viewPub;
  final String privateSpendKey;
  final String privateViewKey;

  static WalletPayload fromCombinedString(String payload) {
    final parts = payload.split(':::');

    return WalletPayload(
      address: parts.isNotEmpty ? parts[0] : '',
      seeds: parts.length > 1 ? parts[1] : '',
      spendPub: parts.length > 2 ? parts[2] : '',
      viewPub: parts.length > 3 ? parts[3] : '',
      privateSpendKey: parts.length > 4 ? parts[4] : '',
      privateViewKey: parts.length > 5 ? parts[5] : '',
    );
  }

  bool get isComplete =>
      address.isNotEmpty &&
      seeds.isNotEmpty &&
      spendPub.isNotEmpty &&
      viewPub.isNotEmpty &&
      privateSpendKey.isNotEmpty &&
      privateViewKey.isNotEmpty;

  Map<String, String> toMap() {
    return {
      'address': address,
      'seeds': seeds,
      'spend_pub': spendPub,
      'view_pub': viewPub,
      'private_spend_key': privateSpendKey,
      'private_view_key': privateViewKey,
    };
  }
}

class AddressValidation {
  const AddressValidation({
    required this.valid,
    required this.type,
    required this.network,
    required this.spendPub,
    required this.viewPub,
    required this.paymentId,
  });

  final bool valid;
  final String type;
  final String network;
  final String spendPub;
  final String viewPub;
  final String paymentId;

  static AddressValidation fromCombinedString(String payload) {
    final parts = payload.split(':::');

    return AddressValidation(
      valid: parts.isNotEmpty && parts[0] == '1',
      type: parts.length > 1 ? parts[1] : '',
      network: parts.length > 2 ? parts[2] : '',
      spendPub: parts.length > 3 ? parts[3] : '',
      viewPub: parts.length > 4 ? parts[4] : '',
      paymentId: parts.length > 5 ? parts[5] : '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'valid': valid,
      'type': type,
      'network': network,
      'spend_pub': spendPub,
      'view_pub': viewPub,
      'payment_id': paymentId,
    };
  }
}

class WalletFfi {
  static final WalletFfi _instance = WalletFfi._internal();
  factory WalletFfi() => _instance;

  late DynamicLibrary _lib;
  late GenerateWalletDart _generateWallet;
  late RestoreWalletDart _restoreWallet;
  late FreeStringDart _freeString;
  late ValidateAddressDart _validateAddress;

  WalletFfi._internal() {
    _lib = _openLibrary();

    // Lookup functions
    _generateWallet =
        _lib
            .lookup<NativeFunction<GenerateWalletC>>('ffi_generate_wallet')
            .asFunction();

    _restoreWallet =
        _lib
            .lookup<NativeFunction<RestoreWalletC>>('ffi_restore_wallet')
            .asFunction();

    _freeString =
        _lib.lookup<NativeFunction<FreeStringC>>('ffi_free').asFunction();
 
   _validateAddress =
    _lib
        .lookup<NativeFunction<ValidateAddressC>>('ffi_validate_address').asFunction();
  }

  DynamicLibrary _openLibrary() {
    if (Platform.isIOS) {
      return DynamicLibrary.process();
    }

    if (Platform.isMacOS) {
      return DynamicLibrary.open('api/macos/libwallet.dylib');
    }

    if (Platform.isAndroid) {
      return _openAndroidLibrary();
    }

    if (Platform.isLinux) {
      return DynamicLibrary.process();
    }

    if (Platform.isWindows) {
      return DynamicLibrary.open('libwallet.dll');
    }

    return DynamicLibrary.process();
  }

 DynamicLibrary _openAndroidLibrary() {
  switch (Abi.current()) {
    case Abi.androidArm:
    case Abi.androidArm64:
    case Abi.androidX64:
      return DynamicLibrary.open('libwallet.so');

    default:
      throw UnsupportedError(
        'Unsupported Android ABI: ${Abi.current()}',
      );
  }
}

  /// Generates a new wallet returning `{ 'address': String, 'seeds': String }`
  Map<String, String> generateNewWallet() {
    final Pointer<Utf8> resultPtr = _generateWallet();
    if (resultPtr == nullptr) {
      throw Exception('Failed to generate wallet via FFI');
    }

    final String resultString = resultPtr.toDartString();

    // Free the C string memory to avoid leaks
    _freeString(resultPtr);

    return WalletPayload.fromCombinedString(resultString).toMap();
  }

  /// restoring a wallet returning `{ 'address': String, 'seeds': String }`
  Map<String, String> restoreWallet(String input_seed) {
    final inputSeedPtr = input_seed.toNativeUtf8();

    try {
      final Pointer<Utf8> resultPtr = _restoreWallet(inputSeedPtr);
      if (resultPtr == nullptr) {
        throw Exception('Failed to restore wallet via FFI');
      }

      final String resultString = resultPtr.toDartString();

      // Free the C string memory to avoid leaks
      _freeString(resultPtr);

      return WalletPayload.fromCombinedString(resultString).toMap();
    } finally {
      malloc.free(inputSeedPtr);
    }
  }

  /// Validates a wallet address returning `{ 'valid': bool, 'type': String, 'network': String }`
  Map<String, dynamic> validateAddress(String address) {
    final addressPtr = address.toNativeUtf8();

    try {
      final Pointer<Utf8> resultPtr = _validateAddress(addressPtr);
      if (resultPtr == nullptr) {
        throw Exception('Failed to validate address via FFI');
      }

      final String resultString = resultPtr.toDartString();

      // Free the C string memory to avoid leaks
      _freeString(resultPtr);

      return AddressValidation.fromCombinedString(resultString).toMap();
    } finally {
      malloc.free(addressPtr);
    }
  }

}
