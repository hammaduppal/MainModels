

CREATE TABLE [Accounting].[AccountReceivablePayments]
(
    [PaymentId]          UNIQUEIDENTIFIER NOT NULL CONSTRAINT [DF_ARPayments_PaymentId] DEFAULT (NEWSEQUENTIALID()),
    [ArId]               UNIQUEIDENTIFIER NOT NULL,
    [CustomerId]         UNIQUEIDENTIFIER NOT NULL,
    [InvoiceId]          UNIQUEIDENTIFIER NULL,
    [BranchId]           UNIQUEIDENTIFIER NULL,
    [JournalEntryId]     UNIQUEIDENTIFIER NULL,

    [Amount]             DECIMAL(18, 2)   NOT NULL,
    [PaymentMethod]      NVARCHAR(50)     NOT NULL CONSTRAINT [DF_ARPayments_PaymentMethod] DEFAULT (N'Cash'),
    [PaymentDate]        DATETIME2(0)     NOT NULL CONSTRAINT [DF_ARPayments_PaymentDate] DEFAULT (SYSUTCDATETIME()),
    [ReferenceNo]        NVARCHAR(100)    NULL,
    [Note]               NVARCHAR(500)    NULL,

    -- Clearing / reconciliation lifecycle (useful for cheques, transfers, POS tenders)
    [Status]             NVARCHAR(20)     NOT NULL CONSTRAINT [DF_ARPayments_Status] DEFAULT (N'Posted'), -- Posted | Cleared | Bounced | Voided
    [ClearedDate]        DATETIME2(0)     NULL,
    [IsVoided]           BIT              NOT NULL CONSTRAINT [DF_ARPayments_IsVoided] DEFAULT (0),
    [VoidedAt]           DATETIME2(0)     NULL,
    [VoidedBy]           UNIQUEIDENTIFIER NULL,
    [VoidReason]         NVARCHAR(250)    NULL,
    [ReversalPaymentId]  UNIQUEIDENTIFIER NULL,

    [CreatedBy]          UNIQUEIDENTIFIER NOT NULL,
    [CreatedAt]          DATETIME2(0)     NOT NULL CONSTRAINT [DF_ARPayments_CreatedAt] DEFAULT (SYSUTCDATETIME()),
    [RowVersion]         ROWVERSION       NOT NULL,

    CONSTRAINT [PK_AccountReceivablePayments] PRIMARY KEY CLUSTERED ([PaymentId] ASC),
    CONSTRAINT [CHK_ARPayments_Amount_Positive] CHECK ([Amount] > 0),
    CONSTRAINT [CHK_ARPayments_Status] CHECK ([Status] IN (N'Posted', N'Cleared', N'Bounced', N'Voided')),
    CONSTRAINT [FK_ARPayments_Reversal] FOREIGN KEY ([ReversalPaymentId])
        REFERENCES [Accounting].[AccountReceivablePayments] ([PaymentId])
);
GO

-- Fast customer payment history & ledger lookups
CREATE NONCLUSTERED INDEX [IX_ARPayments_Customer_Date]
    ON [Accounting].[AccountReceivablePayments] ([CustomerId], [PaymentDate] DESC, [CreatedAt] DESC)
    INCLUDE ([ArId], [InvoiceId], [Amount], [PaymentMethod], [ReferenceNo], [Status], [IsVoided]);
GO

-- Fast invoice/AR installment lookups
CREATE NONCLUSTERED INDEX [IX_ARPayments_ArId]
    ON [Accounting].[AccountReceivablePayments] ([ArId], [IsVoided])
    INCLUDE ([Amount], [PaymentDate], [PaymentMethod], [JournalEntryId]);
GO

-- Journal & branch reconciliation lookups
CREATE NONCLUSTERED INDEX [IX_ARPayments_JournalEntryId]
    ON [Accounting].[AccountReceivablePayments] ([JournalEntryId])
    WHERE [JournalEntryId] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_ARPayments_Branch_Date]
    ON [Accounting].[AccountReceivablePayments] ([BranchId], [PaymentDate] DESC)
    WHERE [BranchId] IS NOT NULL;
GO



 ALTER TABLE [Accounting].[AccountReceivablePayments]
     ADD CONSTRAINT [FK_ARPayments_AccountReceivables]
     FOREIGN KEY ([ArId]) REFERENCES [Accounting].[AccountReceivables] ([Arid]);

 ALTER TABLE [Accounting].[AccountReceivablePayments]
     ADD CONSTRAINT [FK_ARPayments_InvoiceMasters]
     FOREIGN KEY ([InvoiceId]) REFERENCES [INV].[InvoiceMaster] ([InvoiceMasterId]);

 ALTER TABLE [Accounting].[AccountReceivablePayments]
     ADD CONSTRAINT [FK_ARPayments_JournalEntries]
     FOREIGN KEY ([JournalEntryId]) REFERENCES [Accounting].[JournalEntries] ([JournalEntryId]);