namespace Esvika.PrepaymentSolution;

page 60108 "ESV PP Document Picker"
{
    CaptionML = ENU = 'Select Documents', ETI = 'Vali dokumendid';
    PageType = Worksheet;
    SourceTable = "ESV PP Picker Line";
    ApplicationArea = All;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Totals)
            {
                ShowCaption = false;
                field(PaymentAmount; Plan."Payment Amount")
                {
                    CaptionML = ENU = 'Payment Amount', ETI = 'Makse summa';
                    Editable = false;
                    ToolTip = 'Specifies the amount received in the bank transaction.';
                }
                field(AllocatedAmount; AllocatedCash)
                {
                    CaptionML = ENU = 'Allocated Amount', ETI = 'Jaotatud summa';
                    Editable = false;
                    ToolTip = 'Specifies the proposed cash allocation after including the selected documents.';
                }
                field(UnallocatedAmount; UnallocatedCash)
                {
                    CaptionML = ENU = 'Unallocated Amount', ETI = 'Jaotamata summa';
                    Editable = false;
                    ToolTip = 'Specifies the difference between the payment and the proposed cash allocation.';
                }
            }
            repeater(Documents)
            {
                field(Selected; Rec.Selected)
                {
                    ToolTip = 'Specifies whether to add this document to the payment allocation.';
                    trigger OnValidate()
                    var
                        DocumentNo: Code[20];
                    begin
                        DocumentNo := Rec."Document No.";
                        if not Rec.Selected then begin
                            Clear(Rec."Suggested Amount");
                            Clear(Rec."Target Invoice No.");
                        end;
                        CurrPage.SaveRecord();
                        UpdatePreview();
                        Rec.Get(DocumentNo);
                        CurrPage.Update(false);
                    end;
                }
                field(DocumentNo; Rec."Document No.") { Editable = false; ToolTip = 'Specifies the Business Central document number.'; }
                field(DocumentDate; Rec."Document Date") { Editable = false; ToolTip = 'Specifies the order date or the posting date of the customer entry.'; }
                field(ExternalDocumentNo; Rec."External Document No.") { Editable = false; ToolTip = 'Specifies the external reference on the document.'; }
                field(OpenAmount; Rec."Open Amount") { Editable = false; ToolTip = 'Specifies the amount available for allocation.'; }
                field(SuggestedAmount; Rec."Suggested Amount") { Editable = false; ToolTip = 'Specifies the expected allocation for this document.'; }
                field(TargetInvoice; Rec."Target Invoice No.") { Editable = false; Visible = ShowCreditTarget; ToolTip = 'Specifies the invoice proposed as the target for the selected credit memo.'; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(AddSelected)
            {
                CaptionML = ENU = 'Add Selected Documents', ETI = 'Lisa valitud dokumendid';
                Image = Add;
                Enabled = HasSelection;
                ToolTip = 'Adds the selected documents to the draft payment allocation.';
                trigger OnAction()
                var
                    Candidate: Record "ESV PP Picker Line";
                begin
                    CurrPage.SaveRecord();
                    GetSelectedCandidates(Candidate);
                    if Candidate.FindSet() then
                        repeat
                            ConfirmedDocuments.Add(Candidate."Document No.");
                        until Candidate.Next() = 0;
                    CurrPage.Close();
                end;
            }
        }
        area(Promoted)
        {
            actionref(AddSelectedPromoted; AddSelected) { }
        }
    }

    procedure SetPlan(PaymentPlan: Record "ESV PP Payment Plan"; SelectionType: Enum "ESV PP Document Type")
    begin
        Plan := PaymentPlan;
        DocumentType := SelectionType;
        ShowCreditTarget := DocumentType = DocumentType::"Credit Memo";
    end;

    procedure GetConfirmedDocuments(): List of [Code[20]]
    begin
        exit(ConfirmedDocuments);
    end;

    trigger OnOpenPage()
    var
        Picker: Codeunit "ESV PP Document Picker";
        Mgt: Codeunit "ESV PP Allocation Mgt.";
    begin
        Picker.Load(Plan, DocumentType, Rec);
        Mgt.LoadAllocationPreview(Plan.ID, Original);
        Plan.CalcFields("Cash Allocated");
        AllocatedCash := Plan."Cash Allocated";
        UnallocatedCash := Plan."Payment Amount" - AllocatedCash;
    end;

    local procedure GetSelectedCandidates(var Candidate: Record "ESV PP Picker Line")
    begin
        Candidate.Copy(Rec, true);
        Candidate.Reset();
        Candidate.SetRange(Selected, true);
    end;

    local procedure UpdatePreview()
    var
        Preview: Record "ESV PP Allocation" temporary;
        Candidate: Record "ESV PP Picker Line";
        Mgt: Codeunit "ESV PP Allocation Mgt.";
        FirstLineNo: Integer;
        LastLineNo: Integer;
    begin
        GetSelectedCandidates(Candidate);
        HasSelection := Candidate.FindSet();
        AllocatedCash := Plan."Cash Allocated";
        if HasSelection then begin
            if Original.FindSet() then
                repeat
                    Preview := Original;
                    Preview.Insert(false);
                    LastLineNo := Original."Line No.";
                until Original.Next() = 0;
            FirstLineNo := LastLineNo + 10000;
            repeat
                LastLineNo += 10000;
                Preview.Init();
                Preview."Plan ID" := Plan.ID;
                Preview."Line No." := LastLineNo;
                Preview."Document No." := Candidate."Document No.";
                Preview."Document Type" := DocumentType;
                Preview."Open Amount" := Candidate."Open Amount";
                if ShowCreditTarget then
                    Preview.Amount := Preview."Open Amount";
                Preview.Insert(false);
            until Candidate.Next() = 0;
            AllocatedCash := Mgt.FinishAddedDocuments(Plan, DocumentType, FirstLineNo, LastLineNo, Preview);
            LastLineNo := FirstLineNo;
            if Candidate.FindSet() then
                repeat
                    Preview.Get(Plan.ID, LastLineNo);
                    Candidate."Suggested Amount" := Preview.Amount;
                    Candidate."Target Invoice No." := Preview."Credit Target Invoice No.";
                    Candidate.Modify();
                    LastLineNo += 10000;
                until Candidate.Next() = 0;
        end;
        UnallocatedCash := Plan."Payment Amount" - AllocatedCash;
    end;

    var
        Plan: Record "ESV PP Payment Plan";
        Original: Record "ESV PP Allocation" temporary;
        DocumentType: Enum "ESV PP Document Type";
        ConfirmedDocuments: List of [Code[20]];
        AllocatedCash: Decimal;
        UnallocatedCash: Decimal;
        ShowCreditTarget: Boolean;
        HasSelection: Boolean;
}
