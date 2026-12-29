/// Kalórie a živiny. Sacharidy sú bez vlákniny, ako na európskych obaloch.
class Nutrients {
  const Nutrients({
    this.kcal = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.fiber = 0,
    this.alcohol = 0,
    this.salt,
  });

  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double alcohol;

  /// Gramy soli, `null` = nevie sa.
  final double? salt;

  /// Porcia [grams] z množstva [of], pre ktoré hodnoty platia: 100 g pri potravine,
  /// hmotnosť hotového jedla pri recepte.
  Nutrients portion(double grams, {double of = 100}) => Nutrients(
    kcal: kcal * grams / of,
    protein: protein * grams / of,
    carbs: carbs * grams / of,
    fat: fat * grams / of,
    fiber: fiber * grams / of,
    alcohol: alcohol * grams / of,
    salt: salt == null ? null : salt! * grams / of,
  );

  /// Soľ súčtu je známa, len ak ju majú obe časti.
  Nutrients operator +(Nutrients o) => Nutrients(
    kcal: kcal + o.kcal,
    protein: protein + o.protein,
    carbs: carbs + o.carbs,
    fat: fat + o.fat,
    fiber: fiber + o.fiber,
    alcohol: alcohol + o.alcohol,
    salt: salt == null || o.salt == null ? null : salt! + o.salt!,
  );

  Nutrients withSalt(double? salt) =>
      Nutrients(kcal: kcal, protein: protein, carbs: carbs, fat: fat, fiber: fiber, alcohol: alcohol, salt: salt);

  double get macroKcal => 4 * protein + 4 * carbs + 9 * fat + 2 * fiber + 7 * alcohol;

  /// Kalórie sa od súčtu živín líšia o viac než 10 %.
  bool get needsReview => (macroKcal - kcal).abs() > 0.1 * kcal;

  /// To isté pre hodnoty na 100 g písané z obalu: živiny nemusia byť vyplnené a pri nízkych kalóriách robí veľký
  /// rozdiel už zaokrúhlenie.
  bool get mismatched => macroKcal > 0 && needsReview && (macroKcal - kcal).abs() > 8;
}

double alcoholGrams({required double ml, required double percent}) => ml * percent / 100 * 0.789;

double alcoholKcal(double grams, {double sugarG = 0}) => 7 * grams + 4 * sugarG;

/// Nápoj na 100 ml podľa percent alkoholu a gramov cukru alebo iných sacharidov.
Nutrients drinkPer100({required double percent, double carbsG = 0}) {
  final grams = alcoholGrams(ml: 100, percent: percent);
  return Nutrients(
    kcal: alcoholKcal(grams, sugarG: carbsG),
    carbs: carbsG,
    alcohol: grams,
    salt: 0,
  );
}
