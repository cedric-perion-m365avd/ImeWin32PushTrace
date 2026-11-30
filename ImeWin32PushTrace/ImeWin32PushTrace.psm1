#Requires -Version 5.1

Set-StrictMode -Version Latest

function Get-ImeWin32PushTrace {
    <#
    .SYNOPSIS
        Repère dans les journaux locaux de l'Intune Management Extension les marqueurs d'une notification push Win32AppWorkload.

    .DESCRIPTION
        Get-ImeWin32PushTrace lit les fichiers .log de l'Intune Management Extension (IME) sur le poste
        local et y cherche trois marqueurs qui jalonnent une notification push Win32AppWorkload :
        la réception de la notification, la remise au workload Win32 et l'entrée dans la vérification
        des applications.

        La commande est en lecture seule. Elle ne modifie aucun fichier, aucun registre ni aucun objet
        Intune et ne contacte aucune API. Les marqueurs proviennent de l'analyse Patch My PC de la build
        1.106.102.0 de l'IME. Le texte des journaux peut changer d'une build à l'autre.

    .PARAMETER LogPath
        Dossier des journaux de l'IME. La valeur par défaut correspond à l'installation habituelle.
        La source ne documente pas ce chemin : confirmez-le sur vos postes.

    .PARAMETER AgentPath
        Exécutable de l'agent IME, utilisé seulement pour lire sa version et avertir si elle diffère
        de la build de référence.

    .PARAMETER DaysBack
        Fenêtre d'analyse en jours, selon la date de dernière écriture des fichiers. Valeur de 1 à 30.

    .PARAMETER Summary
        Affiche un décompte par étape au lieu du détail des lignes.

    .EXAMPLE
        Get-ImeWin32PushTrace -DaysBack 1 -Verbose

        Affiche le détail des lignes des dernières 24 heures et la version de l'agent.

    .EXAMPLE
        Get-ImeWin32PushTrace -DaysBack 1 -Summary

        Affiche un décompte par étape, pratique pour comparer plusieurs postes pilotes.

    .EXAMPLE
        Get-ImeWin32PushTrace | Export-Csv -Path .\ime-push.csv -NoTypeInformation -Encoding UTF8

        Exporte le résultat en CSV depuis l'appelant.

    .NOTES
        Marqueurs tirés de l'analyse Patch My PC de l'IME 1.106.102.0 (27 septembre 2026).
        Validez le résultat sur un poste pilote avant de confier l'outil au soutien.

    .LINK
        https://trivium365.com/blog/push-win32-intune-journaux-ime-notification-win32appworkload/
    #>
    [CmdletBinding()]
    param(
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$LogPath = 'C:\ProgramData\Microsoft\IntuneManagementExtension\Logs',

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$AgentPath = 'C:\Program Files (x86)\Microsoft Intune Management Extension\Microsoft.Management.Services.IntuneWindowsAgent.exe',

        [Parameter()]
        [ValidateRange(1, 30)]
        [int]$DaysBack = 2,

        [Parameter()]
        [switch]$Summary
    )

    $referenceBuild = '1.106.102.0'

    $markers = [ordered]@{
        '1-Notification recue' = 'PushNotification workload thread start'
        '2-Remise au workload Win32' = 'Win32AppWorkload will now call Win32AppAsync'
        '3-Verification lancee' = 'Starting app check in'
    }

    if (Test-Path -LiteralPath $AgentPath) {
        $version = (Get-Item -LiteralPath $AgentPath).VersionInfo.FileVersion
        Write-Verbose "Version de l'agent IME : $version"
        if ($version -ne $referenceBuild) {
            Write-Warning "Agent $version : les marqueurs ont été documentés sur la build $referenceBuild et peuvent différer."
        }
    }
    else {
        Write-Warning "Agent introuvable à $AgentPath : version non vérifiée."
    }

    if (-not (Test-Path -LiteralPath $LogPath)) {
        throw "Dossier de journaux introuvable : $LogPath"
    }

    $since = (Get-Date).AddDays(-$DaysBack)
    $files = Get-ChildItem -LiteralPath $LogPath -Filter '*.log' -File |
        Where-Object { $_.LastWriteTime -ge $since }

    if (-not $files) {
        Write-Warning "Aucun fichier .log modifié depuis $since dans $LogPath."
        return
    }

    $results = foreach ($file in $files) {
        foreach ($stage in $markers.Keys) {
            $hits = Select-String -LiteralPath $file.FullName -Pattern $markers[$stage] -SimpleMatch
            foreach ($hit in $hits) {
                $text = $hit.Line.Trim()
                if ($text.Length -gt 300) {
                    $text = $text.Substring(0, 300)
                }

                [pscustomobject]@{
                    Etape = $stage
                    MentionWin32AppWorkload = $hit.Line -match 'Win32AppWorkload'
                    Fichier = $file.Name
                    Ligne = $hit.LineNumber
                    FichierModifie = $file.LastWriteTime
                    Extrait = $text
                }
            }
        }
    }

    if (-not $results) {
        Write-Warning "Aucun marqueur trouvé : le push n'a peut-être pas encore atteint ce poste ou les journaux ont été renouvelés."
        return
    }

    if ($Summary) {
        $results | Group-Object -Property Etape |
            Sort-Object -Property Name |
            Select-Object -Property Name, Count
    }
    else {
        $results | Sort-Object -Property Fichier, Ligne
    }
}

function Export-ImeWin32PushTraceReport {
    <#
    .SYNOPSIS
        Écrit un rapport HTML simple à partir des objets retournés par Get-ImeWin32PushTrace.

    .DESCRIPTION
        Export-ImeWin32PushTraceReport prend en entrée les objets de Get-ImeWin32PushTrace et écrit
        un fichier HTML lisible. Le contenu des journaux est échappé avant l'insertion dans le HTML.
        La commande écrit un seul fichier local et ne contacte aucune API.

    .PARAMETER InputObject
        Objets à inclure dans le rapport, fournis par le pipeline ou par le paramètre.

    .PARAMETER Path
        Chemin du fichier HTML à écrire.

    .EXAMPLE
        Get-ImeWin32PushTrace | Export-ImeWin32PushTraceReport -Path .\ime-push.html

        Écrit un rapport HTML des marqueurs relevés sur le poste.

    .NOTES
        Le rapport reprend les propriétés des objets reçus, quel que soit leur nombre.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [pscustomobject[]]$InputObject,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Path
    )

    begin {
        $rows = [System.Collections.Generic.List[object]]::new()
    }

    process {
        foreach ($item in $InputObject) {
            $rows.Add($item)
        }
    }

    end {
        if ($rows.Count -eq 0) {
            Write-Warning 'Aucun objet à inclure : aucun fichier écrit.'
            return
        }

        $generated = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        $properties = @($rows[0].PSObject.Properties.Name)

        $builder = [System.Text.StringBuilder]::new()
        [void]$builder.AppendLine('<!DOCTYPE html>')
        [void]$builder.AppendLine('<html lang="fr"><head><meta charset="utf-8">')
        [void]$builder.AppendLine('<title>Trace push Win32 de l''IME</title>')
        [void]$builder.AppendLine('<style>body{font-family:Segoe UI,Arial,sans-serif;margin:1.5rem}table{border-collapse:collapse;width:100%}th,td{border:1px solid #ccc;padding:.4rem;text-align:left;vertical-align:top}th{background:#f0f0f0}</style>')
        [void]$builder.AppendLine('</head><body>')
        [void]$builder.AppendLine('<h1>Trace push Win32 de l''IME</h1>')
        [void]$builder.AppendLine(('<p>Rapport généré le {0}. Données en lecture seule tirées des journaux locaux de l''IME.</p>' -f $generated))
        [void]$builder.AppendLine('<table>')

        $header = [System.Text.StringBuilder]::new()
        [void]$header.Append('<tr>')
        foreach ($name in $properties) {
            [void]$header.Append(('<th>{0}</th>' -f [System.Security.SecurityElement]::Escape([string]$name)))
        }
        [void]$header.Append('</tr>')
        [void]$builder.AppendLine($header.ToString())

        foreach ($row in $rows) {
            $line = [System.Text.StringBuilder]::new()
            [void]$line.Append('<tr>')
            foreach ($name in $properties) {
                $propInfo = $row.PSObject.Properties[$name]
                if ($propInfo) {
                    $value = [System.Security.SecurityElement]::Escape([string]$propInfo.Value)
                }
                else {
                    $value = ''
                }

                [void]$line.Append(('<td>{0}</td>' -f $value))
            }
            [void]$line.Append('</tr>')
            [void]$builder.AppendLine($line.ToString())
        }

        [void]$builder.AppendLine('</table></body></html>')

        Set-Content -LiteralPath $Path -Value $builder.ToString() -Encoding UTF8
        Write-Verbose "Rapport écrit : $Path"
        Get-Item -LiteralPath $Path
    }
}
