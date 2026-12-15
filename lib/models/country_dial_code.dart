/// Country dial code metadata supporting West African & global phone registration.
class CountryDialCode {
  const CountryDialCode({
    required this.name,
    required this.isoCode,
    required this.dialCode,
    required this.flag,
    required this.exampleNumber,
    this.minDigits = 7,
    this.maxDigits = 12,
  });

  final String name;
  final String isoCode;
  final String dialCode;
  final String flag;
  final String exampleNumber;
  final int minDigits;
  final int maxDigits;

  static const List<CountryDialCode> supportedCountries = [
    CountryDialCode(
      name: 'Nigeria',
      isoCode: 'NG',
      dialCode: '+234',
      flag: '🇳🇬',
      exampleNumber: '803 123 4567',
      minDigits: 10,
      maxDigits: 11,
    ),
    CountryDialCode(
      name: 'Niger',
      isoCode: 'NE',
      dialCode: '+227',
      flag: '🇳🇪',
      exampleNumber: '90 12 34 56',
      minDigits: 8,
      maxDigits: 8,
    ),
    CountryDialCode(
      name: 'Mali',
      isoCode: 'ML',
      dialCode: '+223',
      flag: '🇲🇱',
      exampleNumber: '70 12 34 56',
      minDigits: 8,
      maxDigits: 8,
    ),
    CountryDialCode(
      name: 'Senegal',
      isoCode: 'SN',
      dialCode: '+221',
      flag: '🇸🇳',
      exampleNumber: '77 123 45 67',
      minDigits: 9,
      maxDigits: 9,
    ),
    CountryDialCode(
      name: 'Ghana',
      isoCode: 'GH',
      dialCode: '+233',
      flag: '🇬🇭',
      exampleNumber: '24 123 4567',
      minDigits: 9,
      maxDigits: 10,
    ),
    CountryDialCode(
      name: 'Cameroon',
      isoCode: 'CM',
      dialCode: '+237',
      flag: '🇨🇲',
      exampleNumber: '6 71 23 45 67',
      minDigits: 9,
      maxDigits: 9,
    ),
    CountryDialCode(
      name: 'Chad',
      isoCode: 'TD',
      dialCode: '+235',
      flag: '🇹🇩',
      exampleNumber: '63 12 34 56',
      minDigits: 8,
      maxDigits: 8,
    ),
    CountryDialCode(
      name: 'Burkina Faso',
      isoCode: 'BF',
      dialCode: '+226',
      flag: '🇧🇫',
      exampleNumber: '70 12 34 56',
      minDigits: 8,
      maxDigits: 8,
    ),
    CountryDialCode(
      name: 'Benin',
      isoCode: 'BJ',
      dialCode: '+229',
      flag: '🇧🇯',
      exampleNumber: '97 12 34 56',
      minDigits: 8,
      maxDigits: 10,
    ),
    CountryDialCode(
      name: 'Côte d’Ivoire',
      isoCode: 'CI',
      dialCode: '+225',
      flag: '🇨🇮',
      exampleNumber: '07 12 34 56 78',
      minDigits: 8,
      maxDigits: 10,
    ),
    CountryDialCode(
      name: 'Togo',
      isoCode: 'TG',
      dialCode: '+228',
      flag: '🇹🇬',
      exampleNumber: '90 12 34 56',
      minDigits: 8,
      maxDigits: 8,
    ),
    CountryDialCode(
      name: 'Guinea',
      isoCode: 'GN',
      dialCode: '+224',
      flag: '🇬🇳',
      exampleNumber: '620 12 34 56',
      minDigits: 8,
      maxDigits: 9,
    ),
    CountryDialCode(
      name: 'Sudan',
      isoCode: 'SD',
      dialCode: '+249',
      flag: '🇸🇩',
      exampleNumber: '91 123 4567',
      minDigits: 9,
      maxDigits: 9,
    ),
    CountryDialCode(
      name: 'Saudi Arabia',
      isoCode: 'SA',
      dialCode: '+966',
      flag: '🇸🇦',
      exampleNumber: '50 123 4567',
      minDigits: 9,
      maxDigits: 9,
    ),
    CountryDialCode(
      name: 'United Kingdom',
      isoCode: 'GB',
      dialCode: '+44',
      flag: '🇬🇧',
      exampleNumber: '7700 900123',
      minDigits: 10,
      maxDigits: 11,
    ),
    CountryDialCode(
      name: 'United States',
      isoCode: 'US',
      dialCode: '+1',
      flag: '🇺🇸',
      exampleNumber: '202 555 0148',
      minDigits: 10,
      maxDigits: 10,
    ),
  ];

  static CountryDialCode get defaultCountry => supportedCountries.first;
}
