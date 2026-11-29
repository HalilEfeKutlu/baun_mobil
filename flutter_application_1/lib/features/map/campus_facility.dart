import 'package:latlong2/latlong.dart';

class CampusFacility {
  const CampusFacility({
    required this.name,
    required this.category,
    required this.address,
    required this.phone,
    this.hours,
    this.coordinates,
  });

  final String name;
  final String category;
  final String address;
  final String phone;
  final String? hours;
  final LatLng? coordinates;
}

const cagisFacilities = <CampusFacility>[
  CampusFacility(
    name: 'Fen-Edebiyat Fakültesi',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 612 10 00',
  ),
  CampusFacility(
    name: 'Güzel Sanatlar Fakültesi',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 241 00 96',
  ),
  CampusFacility(
    name: 'Hukuk Fakültesi',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 612 11 20',
  ),
  CampusFacility(
    name: 'İktisadi ve İdari Bilimler Fakültesi',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 249 04 64',
  ),
  CampusFacility(
    name: 'Mimarlık Fakültesi',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 612 12 39',
  ),
  CampusFacility(
    name: 'Mühendislik Fakültesi',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 612 11 94',
  ),
  CampusFacility(
    name: 'Sağlık Bilimleri Fakültesi',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 244 00 10',
  ),
  CampusFacility(
    name: 'Tıp Fakültesi',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 612 14 61',
  ),
  CampusFacility(
    name: 'Turizm Fakültesi',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 612 13 53',
  ),
  CampusFacility(
    name: 'Veteriner Fakültesi',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 613 66 92',
  ),
  CampusFacility(
    name: 'Spor Bilimleri Fakültesi',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 239 18 38',
  ),
  CampusFacility(
    name: 'Balıkesir Meslek Yüksekokulu',
    category: 'Fakülteler',
    address: 'Çağış Yerleşkesi, Bigadiç Yolu 17. km',
    phone: '0266 612 12 09',
  ),
  CampusFacility(
    name: 'Mehmet Akif Ersoy Merkez Kütüphanesi',
    category: 'Hizmetler',
    address: 'Çağış Yerleşkesi',
    phone: '0266 612 14 50',
    hours: 'Eğitim döneminde yayımlanmış saat: 08.00–20.30',
  ),
  CampusFacility(
    name: 'Merkez Yemekhane',
    category: 'Hizmetler',
    address: 'Çağış Yerleşkesi',
    phone: '0266 612 14 00',
  ),
  CampusFacility(
    name: 'Burhan Erdayı Spor Salonu',
    category: 'Spor',
    address: 'Çağış Yerleşkesi',
    phone: '0266 612 14 00',
  ),
  CampusFacility(
    name: 'Yarı Olimpik Yüzme Havuzu',
    category: 'Spor',
    address: 'Çağış Yerleşkesi',
    phone: '0266 612 14 00',
  ),
  CampusFacility(
    name: 'Alparslan Türkeş Spor Kompleksi',
    category: 'Spor',
    address: 'Çağış Yerleşkesi',
    phone: '0266 612 14 00',
  ),
];
