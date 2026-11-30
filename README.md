# ImeWin32PushTrace

ImeWin32PushTrace est un module PowerShell en lecture seule. Il repère dans les journaux locaux de l'Intune Management Extension (IME) les marqueurs des premières étapes d'une notification push Win32AppWorkload sur un poste pilote.

## À quoi sert l'outil et pourquoi maintenant

Selon l'analyse de Patch My PC publiée le 27 septembre 2026, l'annonce What's new d'Intune range cette nouveauté dans la version de service 2609 (semaine du 28 septembre 2026). La phrase citée est : « Microsoft Intune now uses push notifications for admin-initiated and service-side changes to Win32 apps. »

Cette notification avance la vérification de l'IME. Elle ne transporte ni le programme d'installation ni les règles de détection ni l'affectation complète. L'IME contacte ensuite Intune, récupère les affectations en vigueur puis détermine quoi installer. Le moment où la vérification démarre change. Le reste du traitement ne change pas.

Quand une application affectée en mode Requis tarde sur un poste en ligne, il est tentant de conclure à un échec. Souvent l'IME n'a tout simplement pas encore vérifié la nouvelle affectation. Avant de réviser vos délais de soutien, il vaut mieux lire les journaux de quelques postes pilotes. Ce module sépare trois moments que les billets de soutien confondent : la notification reçue, la vérification lancée puis l'installation terminée. Il s'arrête volontairement à l'entrée dans la vérification.

## Prérequis

- Windows PowerShell 5.1 ou PowerShell 7.
- Les cmdlets intégrées des modules Microsoft.PowerShell.Management et Microsoft.PowerShell.Utility. Aucun module supplémentaire n'est requis.
- Aucune permission Microsoft Graph ni aucun rôle de locataire. L'outil ne contacte aucune API et ne modifie aucun objet Intune, aucun fichier ni le registre.
- Permissions minimales : un compte local capable de lire le dossier des journaux de l'IME. En cas d'accès refusé, relancez dans une session élevée.

## Installation

- Téléchargez le dépôt puis copiez le dossier `ImeWin32PushTrace` sur le poste pilote.
- Importez le module : `Import-Module .\ImeWin32PushTrace\ImeWin32PushTrace.psd1`
- Listez les commandes : `Get-Command -Module ImeWin32PushTrace`
- Si l'importation est bloquée, consultez votre stratégie d'exécution avec `Get-ExecutionPolicy` puis ajustez-la selon vos règles internes.

## Exemples d'utilisation

```powershell
# Détail des lignes des dernières 24 heures avec la version de l'agent
Get-ImeWin32PushTrace -DaysBack 1 -Verbose

# Décompte par étape, pratique pour comparer plusieurs postes pilotes
Get-ImeWin32PushTrace -DaysBack 1 -Summary

# Export CSV réalisé par l'appelant
Get-ImeWin32PushTrace | Export-Csv -Path .\ime-push.csv -NoTypeInformation -Encoding UTF8

# Rapport HTML simple
Get-ImeWin32PushTrace | Export-ImeWin32PushTraceReport -Path .\ime-push.html
```

## Exemple de sortie

L'exemple ci-dessous est fictif. Il sert seulement à illustrer la forme de la sortie et ne provient d'aucune exécution réelle.

```text
Etape                   : 1-Notification recue
MentionWin32AppWorkload : True
Fichier                 : IntuneManagementExtension.log
Ligne                   : 1284
FichierModifie          : 2026-11-12 09:31:14
Extrait                 : [Win32App] PushNotification workload thread start intent: Win32AppWorkload ...

Etape                   : 3-Verification lancee
MentionWin32AppWorkload : False
Fichier                 : IntuneManagementExtension.log
Ligne                   : 1290
FichierModifie          : 2026-11-12 09:31:16
Extrait                 : [Win32App] Starting app check in ...
```

Avec `-Summary`, la sortie se réduit à un décompte par étape :

```text
Name                        Count
----                        -----
1-Notification recue            1
3-Verification lancee           1
```

## Limites connues

- Les chemins par défaut de `-LogPath` et `-AgentPath` correspondent à l'installation habituelle de l'IME. La source ne les documente pas : confirmez-les sur vos postes.
- Les marqueurs ont été relevés par Patch My PC sur la build 1.106.102.0. Le module affiche un avertissement si la version de l'agent diffère car le texte des journaux peut changer.
- Le marqueur « Starting app check in » apparaît aussi lors des vérifications planifiées. Seule une réception « PushNotification workload thread start » qui le précède de peu laisse penser que la vérification vient du push.
- Le découpage des deux derniers marqueurs reprend l'interprétation publiée par l'auteur à partir de la ligne de Patch My PC.
- Le module s'arrête à l'entrée dans la vérification. Pour confirmer l'installation, consultez l'état de l'application dans Intune.
- Le déploiement se fait par phases. Le délai de « quelques minutes » entre l'affectation et la notification est une observation de Patch My PC et non un engagement de Microsoft.
- Je n'ai pas exécuté ce module : validez-le sur un poste pilote avant de le confier au soutien.

## Article et sources

- Article : https://trivium365.com/blog/push-win32-intune-journaux-ime-notification-win32appworkload/
- Source citée : Faster Win32 App Delivery in Intune with Push Notifications, Patch My PC, 27 septembre 2026. https://patchmypc.com/blog/faster-win32-app-delivery-in-intune/
- Annonce Microsoft citée dans cette source : What's new in Intune, version de service 2609, semaine du 28 septembre 2026. La source utilisée ne fournit aucune adresse Microsoft directe.


## Démonstration en vidéo

https://www.youtube.com/watch?v=cXjxCr0mmkY
