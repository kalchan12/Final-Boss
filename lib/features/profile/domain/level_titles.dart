/// Maps numeric levels to rank titles from GAMIFICATION.md section 4.
class LevelTitles {
  const LevelTitles._();

  static String titleForLevel(int level) {
    if (level <= 1) return 'Rookie';
    if (level <= 3) return 'Apprentice';
    if (level <= 5) return 'Scholar';
    if (level <= 8) return 'Strategist';
    if (level <= 11) return 'Master';
    return 'Legend';
  }
}
