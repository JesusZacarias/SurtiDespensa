enum MealMoment {
  breakfast('Desayuno'),
  lunch('Comida'),
  dinner('Cena'),
  snack('Colación'),
  custom('Personalizado');

  const MealMoment(this.label);

  final String label;
}
