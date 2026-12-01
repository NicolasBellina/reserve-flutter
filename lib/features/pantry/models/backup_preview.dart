/// Résultat de validation affiché avant de confirmer une fusion JSON.
class BackupPreview {
  const BackupPreview({
    required this.total,
    required this.added,
    required this.updated,
  });

  final int total;
  final int added;
  final int updated;
}
