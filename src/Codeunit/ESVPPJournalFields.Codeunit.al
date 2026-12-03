namespace Esvika.PrepaymentSolution;

using Microsoft.Bank.Reconciliation;

codeunit 60110 "ESV PP Journal Fields"
{
    procedure Refresh(PlanID: Guid)
    var
        BankLine: Record "Bank Acc. Reconciliation Line";
        Plan: Record "ESV PP Payment Plan";
        Mgt: Codeunit "ESV PP Allocation Mgt.";
        JournalStatus: Enum "ESV PP Journal Status";
        Documents: Text;
    begin
        BankLine.ReadIsolation(IsolationLevel::UpdLock);
        if not BankLine.GetBySystemId(PlanID) then
            exit;
        if Plan.Get(PlanID) then begin
            case Plan.Status of
                Plan.Status::Draft:
                    JournalStatus := JournalStatus::Draft;
                Plan.Status::Approved:
                    JournalStatus := JournalStatus::Approved;
                Plan.Status::Posted:
                    JournalStatus := JournalStatus::Posted;
                Plan.Status::Cancelled:
                    JournalStatus := JournalStatus::Cancelled;
            end;
            Documents := Mgt.GetDocumentReferences(PlanID);
            if StrLen(Documents) > MaxStrLen(BankLine."ESV PP Documents") then
                Documents := CopyStr(Documents, 1, MaxStrLen(BankLine."ESV PP Documents") - 3) + '...';
        end;
        if (BankLine."ESV PP Status" = JournalStatus) and (BankLine."ESV PP Documents" = Documents) then
            exit;
        BankLine."ESV PP Status" := JournalStatus;
        BankLine."ESV PP Documents" := CopyStr(Documents, 1, MaxStrLen(BankLine."ESV PP Documents"));
        BankLine.Modify(false);
    end;

    [EventSubscriber(ObjectType::Table, Database::"ESV PP Allocation", 'OnAfterDeleteEvent', '', false, false)]
    local procedure RefreshAfterAllocationDeleted(var Rec: Record "ESV PP Allocation"; RunTrigger: Boolean)
    begin
        if not Rec.IsTemporary() then
            Refresh(Rec."Plan ID");
    end;
}
