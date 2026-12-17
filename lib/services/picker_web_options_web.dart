// ignore: depend_on_referenced_packages
import 'package:file_picker_web/file_picker_web.dart';

/// Désactive l'annulation déduite du retour de focus de la fenêtre,
/// qui peut renvoyer une liste vide alors qu'un fichier a été choisi.
FilePickerWebOptions pickerWebOptions() =>
    const FilePickerWebOptions(cancelUploadOnWindowBlur: false);
