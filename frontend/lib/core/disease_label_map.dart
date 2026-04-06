const Map<String, String> kDiseaseVietnameseMap = {
  'Bacterial Leaf Blight':   'Bệnh bạc lá lúa',
  'Brown Spot':              'Bệnh đốm nâu',
  'Healthy Rice Leaf':       'Lá lúa khỏe mạnh',
  'Leaf Blast':              'Bệnh đạo ôn lá',
  'Leaf scald':              'Bệnh cháy bìa lá',
  'Narrow Brown Leaf Spot':  'Bệnh đốm nâu hẹp',
  'Rice Hispa':              'Sâu gai hại lúa',
  'Sheath Blight':           'Bệnh khô vằn',
};

/// Trả về tên tiếng Việt nếu có, fallback về tên gốc tiếng Anh.
String toVietnameseName(String englishLabel) {
  return kDiseaseVietnameseMap[englishLabel] ?? englishLabel;
}

/// Kiểm tra label có phải là "lá khỏe" không (dùng để lọc ở UI).
bool isHealthyLabel(String label) => label == 'Healthy Rice Leaf';