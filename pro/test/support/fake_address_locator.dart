import 'package:wineshare_pro/repository/address_locator.dart';

/// Localisateur factice des tests : jamais le vrai géocodeur ni le réseau. [calls] garde les adresses demandées ;
/// [result] est ce qu'il rend (`null` = adresse non localisée).
class FakeAddressLocator implements AddressLocator {
  FakeAddressLocator({this.result = const LocatedAddress(lat: 48.8651, lng: 2.3799)});

  LocatedAddress? result;

  final calls = <String>[];

  @override
  Future<LocatedAddress?> locate(String address) async {
    calls.add(address);
    return result;
  }
}
