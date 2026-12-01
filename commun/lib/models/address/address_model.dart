import 'package:commun/enums/address_label.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'address_model.freezed.dart';
part 'address_model.g.dart';

@freezed
abstract class AddressModel with _$AddressModel {
  factory AddressModel({String? streetName, String? streetNumber, String? zipCode, String? city, AddressLabel? addressLabel}) = _AddressModel;
  factory AddressModel.fromJson(Map<String, dynamic> json) => _$AddressModelFromJson(json);
}
