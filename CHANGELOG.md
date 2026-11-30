# Journal des modifications

Le format s'inspire de Keep a Changelog et le projet suit le versionnage sémantique.

## [1.0.0] - 2026-11-12

### Ajouté
- Première version publique du module ImeWin32PushTrace.
- Commande Get-ImeWin32PushTrace qui repère dans les journaux locaux de l'IME les marqueurs de réception, de remise au workload Win32 et d'entrée dans la vérification des applications.
- Commande Export-ImeWin32PushTraceReport qui écrit un rapport HTML simple à partir des objets retournés.
- Paramètres LogPath, AgentPath, DaysBack et Summary pour Get-ImeWin32PushTrace.
- Manifeste de module, licence MIT et documentation en français.
