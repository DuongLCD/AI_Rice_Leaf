enum DiseaseStatus {
  active,
  recovered,
  incorrect
}

String statusToString(DiseaseStatus s) => s.name;

DiseaseStatus statusFromString(String s) {
  return DiseaseStatus.values.firstWhere(
    (e) => e.name == s,
    orElse: () => DiseaseStatus.active,
  );
}