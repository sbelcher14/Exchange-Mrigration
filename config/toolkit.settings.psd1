@{
    OutputRoot = '.\output'

    Thresholds = @{
        CertificateExpiryWarningDays = 60
        QueueMessageCountWarning     = 100
        QueueMessageCountCritical    = 500
        DatabaseCopyQueueWarning     = 10
        DatabaseReplayQueueWarning   = 50
        MigrationStalledWarningHours = 12
        MailboxStaleDays             = 90
        MailboxLargeSizeGB           = 75
        ADReplicationMaxDeltaMinutes = 60
    }

    RequiredExchangeServices = @(
        'MSExchangeADTopology',
        'MSExchangeDiagnostics',
        'MSExchangeHM',
        'MSExchangeIS',
        'MSExchangeMailboxAssistants',
        'MSExchangeRepl',
        'MSExchangeServiceHost',
        'MSExchangeTransport',
        'W3SVC',
        'WAS'
    )

    ExchangeSecurityBaseline = @{
        RequireTlsForHybridConnectors = $true
        MinimumCertificateDays        = 30
        BlockAnonymousRelayByDefault  = $true
    }
}
