import 'package:latlong2/latlong.dart';

/// A university location. Coordinates are included only where a map pin could
/// be verified; otherwise the address remains available for external directions.
class CampusLocation {
  const CampusLocation({
    required this.name,
    required this.address,
    required this.phone,
    this.coordinates,
    this.units = const [],
  });

  final String name;
  final String address;
  final String phone;
  final LatLng? coordinates;
  final List<String> units;

  Uri get directionsUri => Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': '$name, $address',
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is CampusLocation && other.name == name;

  @override
  int get hashCode => name.hashCode;
}

/// Campus and contact details sourced from BAÜN's published contact list.
/// Missing coordinates are intentionally not guessed.
const campusLocations = <CampusLocation>[
  CampusLocation(
    name: 'Çağış Yerleşkesi',
    address: 'Bigadiç Yolu 17. km, 10145 Altıeylül / Balıkesir',
    phone: '0266 612 14 00',
    coordinates: LatLng(39.5412592, 28.0069744),
    units: ['Rektörlük', 'Balıkesir MYO'],
  ),
  CampusLocation(
    name: 'Necatibey Eğitim Yerleşkesi',
    address: 'Dinkçiler Mahallesi, Soma Caddesi, Altıeylül / Balıkesir',
    phone: '0266 241 27 62',
    coordinates: LatLng(39.6390520, 27.8771845),
    units: ['Necatibey Eğitim Fakültesi'],
  ),
  CampusLocation(
    name: 'Ayvalık Yerleşkesi',
    address: 'Ali Çetinkaya Mahallesi, 3054 Sokak No: 2/3, Ayvalık / Balıkesir',
    phone: '0266 331 31 02',
    coordinates: LatLng(39.332476, 26.7140723),
    units: ['Ayvalık MYO'],
  ),
  CampusLocation(
    name: 'Bigadiç Yerleşkesi',
    address: 'Çavuş Mahallesi, Atatürk Caddesi No: 149, Bigadiç / Balıkesir',
    phone: '0266 614 69 11',
    coordinates: LatLng(39.3978705, 28.1273024),
    units: ['Bigadiç MYO'],
  ),
  CampusLocation(
    name: 'Burhaniye Yerleşkesi',
    address:
        'Ören Mahallesi, Enver Güreli Caddesi No: 82/1, Burhaniye / Balıkesir',
    phone: '0266 414 36 71',
    coordinates: LatLng(39.50177, 26.949625),
    units: ['Burhaniye MYO', 'Burhaniye Uygulamalı Bilimler'],
  ),
  CampusLocation(
    name: 'Dursunbey Yerleşkesi',
    address: 'Bozyokuş Mahallesi, Zihni Özger Caddesi, Hıdırlık Mevkii, Dursunbey / Balıkesir',
    phone: '0266 662 49 40',
    units: ['Dursunbey MYO'],
  ),
  CampusLocation(
    name: 'Edremit Sivil Havacılık Yerleşkesi',
    address:
        'Çamlıbel Mahallesi, Çanakkale Bulvarı No: 466, Edremit / Balıkesir',
    phone: '0266 384 99 92',
    coordinates: LatLng(39.5848713, 26.8711751),
    units: ['Edremit Sivil Havacılık Yüksekokulu'],
  ),
  CampusLocation(
    name: 'Edremit MYO Yerleşkesi',
    address:
        'Tuzcumurat Mahallesi, Hamdibey Caddesi No: 198, Edremit / Balıkesir',
    phone: '0266 373 57 50',
    coordinates: LatLng(39.607622, 27.0414248),
    units: ['Edremit MYO'],
  ),
  CampusLocation(
    name: 'Altınoluk Yerleşkesi',
    address:
        'İskele Mahallesi, Fevzi Çakmak Caddesi No: 39, Edremit / Balıkesir',
    phone: '0266 396 15 52',
    coordinates: LatLng(39.568216, 26.758918),
    units: ['Altınoluk MYO'],
  ),
  CampusLocation(
    name: 'Havran Yerleşkesi',
    address:
        'Ebubekir Mahallesi, Cumhuriyet Caddesi No: 218, Havran / Balıkesir',
    phone: '0266 432 11 11',
    coordinates: LatLng(39.55867, 27.08459),
    units: ['Havran MYO'],
  ),
  CampusLocation(
    name: 'İvrindi Yerleşkesi',
    address:
        'Bedrettin Mahallesi, Yusuf Kurt Sokak No: 16, İvrindi / Balıkesir',
    phone: '0266 456 15 04',
    coordinates: LatLng(39.587718, 27.483054),
    units: ['İvrindi Sağlık Hizmetleri MYO'],
  ),
  CampusLocation(
    name: 'Kepsut Yerleşkesi',
    address: 'Kasapzade Mahallesi, Burhan Alkan Bulvarı No: 22/1, Kepsut / Balıkesir',
    phone: '0266 576 13 13',
    units: ['Kepsut MYO'],
  ),
  CampusLocation(
    name: 'Savaştepe Yerleşkesi',
    address: 'Fatih Mahallesi, Dinçer Sokak No: 29, Savaştepe / Balıkesir',
    phone: '0266 552 29 03',
    units: ['Savaştepe MYO'],
  ),
  CampusLocation(
    name: 'Sındırgı Yerleşkesi',
    address:
        'Rızaiye Mahallesi, Katip Çelebi Caddesi No: 7, Sındırgı / Balıkesir',
    phone: '0266 516 17 03',
    coordinates: LatLng(39.232421, 28.178810),
    units: ['Sındırgı MYO'],
  ),
];
