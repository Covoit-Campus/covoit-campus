/// Heure sans date ni dépendance à Flutter Material (ex. début d'un cours).
typedef Heure = ({int heure, int minute});

/// « 08:05 »
String texteHeure(Heure heure) =>
    '${heure.heure.toString().padLeft(2, '0')}:'
    '${heure.minute.toString().padLeft(2, '0')}';
