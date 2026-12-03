namespace Esvika.PrepaymentSolution;

using Microsoft.Sales.Document;
using Microsoft.Sales.History;
using Microsoft.Sales.Receivables;

codeunit 60112 "ESV PP Document Picker"
{
    procedure Load(Plan: Record "ESV PP Payment Plan"; DocumentType: Enum "ESV PP Document Type"; var Candidate: Record "ESV PP Picker Line")
    var
        Allocation: Record "ESV PP Allocation";
        Excluded: Dictionary of [Code[20], Boolean];
    begin
        Allocation.SetRange("Plan ID", Plan.ID);
        Allocation.SetLoadFields("Document No.");
        if Allocation.FindSet() then
            repeat
                Excluded.Add(Allocation."Document No.", true);
            until Allocation.Next() = 0;
        if DocumentType = DocumentType::Order then
            LoadOrders(Plan, Excluded, Candidate)
        else
            LoadPostedDocuments(Plan, DocumentType, Excluded, Candidate);
    end;

    local procedure LoadOrders(Plan: Record "ESV PP Payment Plan"; Excluded: Dictionary of [Code[20], Boolean]; var Candidate: Record "ESV PP Picker Line")
    var
        Order: Record "Sales Header";
        Mgt: Codeunit "ESV PP Allocation Mgt.";
        Available: Decimal;
    begin
        Order.SetRange("Document Type", Order."Document Type"::Order);
        Order.SetRange("Bill-to Customer No.", Plan."Customer No.");
        Order.SetRange("Currency Code", Plan."Currency Code");
        Order.SetLoadFields("No.", "Document Type", "Bill-to Customer No.", "Currency Code", "Document Date", "External Document No.");
        if Order.FindSet() then
            repeat
                if not Excluded.ContainsKey(Order."No.") then
                    if Mgt.TryOrderAvailable(Order, Plan.ID, Available) then
                        InsertCandidate(Candidate, Order."No.", Order."Document Date", Order."External Document No.", Available);
            until Order.Next() = 0;
    end;

    local procedure LoadPostedDocuments(Plan: Record "ESV PP Payment Plan"; DocumentType: Enum "ESV PP Document Type"; Excluded: Dictionary of [Code[20], Boolean]; var Candidate: Record "ESV PP Picker Line")
    var
        Entry: Record "Cust. Ledger Entry";
        Invoice: Record "Sales Invoice Header";
        Credit: Record "Sales Cr.Memo Header";
        Seen: Dictionary of [Code[20], Boolean];
        EntryReserved: Dictionary of [Integer, Decimal];
        InvoiceReserved: Dictionary of [Code[20], Decimal];
        Reserved: Decimal;
        CreditReserved: Decimal;
        Available: Decimal;
    begin
        LoadReservations(Plan, EntryReserved, InvoiceReserved);
        Entry.SetRange("Customer No.", Plan."Customer No.");
        Entry.SetRange("Currency Code", Plan."Currency Code");
        Entry.SetRange(Open, true);
        Entry.SetRange(Reversed, false);
        if DocumentType = DocumentType::Invoice then
            Entry.SetRange("Document Type", Entry."Document Type"::Invoice)
        else
            Entry.SetRange("Document Type", Entry."Document Type"::"Credit Memo");
        Invoice.SetLoadFields("Bill-to Customer No.", "Currency Code");
        Credit.SetLoadFields("Bill-to Customer No.", "Currency Code");
        Entry.SetLoadFields("Entry No.", "Document No.", "Posting Date", "External Document No.");
        Entry.SetAutoCalcFields("Remaining Amount");
        if Entry.FindSet() then
            repeat
                if not Excluded.ContainsKey(Entry."Document No.") then
                    if Seen.ContainsKey(Entry."Document No.") then begin
                        if Candidate.Get(Entry."Document No.") then
                            Candidate.Delete();
                    end else begin
                        Seen.Add(Entry."Document No.", true);
                        if not EntryReserved.Get(Entry."Entry No.", Reserved) then
                            Reserved := 0;
                        if (DocumentType = DocumentType::Invoice) and (Entry."Remaining Amount" > 0) then begin
                            if not InvoiceReserved.Get(Entry."Document No.", CreditReserved) then
                                CreditReserved := 0;
                            Available := Entry."Remaining Amount" - Reserved - CreditReserved;
                            if Available > 0 then
                                if Invoice.Get(Entry."Document No.") then
                                    if (Invoice."Bill-to Customer No." = Plan."Customer No.") and (Invoice."Currency Code" = Plan."Currency Code") then
                                        InsertCandidate(Candidate, Entry."Document No.", Entry."Posting Date", Entry."External Document No.", Available);
                        end;
                        if (DocumentType = DocumentType::"Credit Memo") and (Entry."Remaining Amount" < 0) then begin
                            Available := -Entry."Remaining Amount" - Reserved;
                            if Available > 0 then
                                if Credit.Get(Entry."Document No.") then
                                    if (Credit."Bill-to Customer No." = Plan."Customer No.") and (Credit."Currency Code" = Plan."Currency Code") then
                                        InsertCandidate(Candidate, Entry."Document No.", Entry."Posting Date", Entry."External Document No.", Available);
                        end;
                    end;
            until Entry.Next() = 0;
    end;

    local procedure LoadReservations(Plan: Record "ESV PP Payment Plan"; var EntryReserved: Dictionary of [Integer, Decimal]; var InvoiceReserved: Dictionary of [Code[20], Decimal])
    var
        Allocation: Record "ESV PP Allocation";
        OtherPlan: Record "ESV PP Payment Plan";
        ActivePlans: Dictionary of [Guid, Boolean];
        IsActive: Boolean;
        Reserved: Decimal;
        Total: Decimal;
    begin
        Allocation.SetRange("Customer No.", Plan."Customer No.");
        Allocation.SetRange("Currency Code", Plan."Currency Code");
        Allocation.SetFilter("Plan ID", '<>%1', Plan.ID);
        Allocation.SetFilter("Document Type", '<>%1', Allocation."Document Type"::Order);
        Allocation.SetLoadFields("Plan ID", "Document Type", "Target Entry No.", "Credit Target Invoice No.", Amount, "Applied Amount");
        OtherPlan.SetLoadFields(Status);
        if Allocation.FindSet() then
            repeat
                if not ActivePlans.Get(Allocation."Plan ID", IsActive) then begin
                    IsActive := OtherPlan.Get(Allocation."Plan ID") and (OtherPlan.Status in [OtherPlan.Status::Approved, OtherPlan.Status::Posted]);
                    ActivePlans.Add(Allocation."Plan ID", IsActive);
                end;
                if IsActive then begin
                    Reserved := Allocation.Amount - Allocation."Applied Amount";
                    if not EntryReserved.Get(Allocation."Target Entry No.", Total) then
                        Total := 0;
                    EntryReserved.Set(Allocation."Target Entry No.", Total + Reserved);
                    if (Allocation."Document Type" = Allocation."Document Type"::"Credit Memo") and
                       (Allocation."Credit Target Invoice No." <> '')
                    then begin
                        if not InvoiceReserved.Get(Allocation."Credit Target Invoice No.", Total) then
                            Total := 0;
                        InvoiceReserved.Set(Allocation."Credit Target Invoice No.", Total + Reserved);
                    end;
                end;
            until Allocation.Next() = 0;
    end;

    local procedure InsertCandidate(var Candidate: Record "ESV PP Picker Line"; DocumentNo: Code[20]; DocumentDate: Date; ExternalDocumentNo: Code[35]; Available: Decimal)
    begin
        if Available <= 0 then
            exit;
        Candidate.Init();
        Candidate."Document No." := DocumentNo;
        Candidate."Document Date" := DocumentDate;
        Candidate."External Document No." := ExternalDocumentNo;
        Candidate."Open Amount" := Available;
        Candidate.Insert();
    end;
}
