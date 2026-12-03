namespace Esvika.PrepaymentSolution;

using Microsoft.Bank.Reconciliation;

codeunit 60111 "ESV PP Journal Upgrade"
{
    Subtype = Upgrade;
    Permissions = tabledata "Bank Acc. Reconciliation Line" = RM,
        tabledata "ESV PP Payment Plan" = R,
        tabledata "ESV PP Allocation" = R;

    trigger OnUpgradePerCompany()
    var
        BankLine: Record "Bank Acc. Reconciliation Line";
        JournalFields: Codeunit "ESV PP Journal Fields";
    begin
        BankLine.SetRange("Statement Type", BankLine."Statement Type"::"Payment Application");
        BankLine.SetLoadFields(SystemId);
        if BankLine.FindSet() then
            repeat
                JournalFields.Refresh(BankLine.SystemId);
            until BankLine.Next() = 0;
    end;
}
