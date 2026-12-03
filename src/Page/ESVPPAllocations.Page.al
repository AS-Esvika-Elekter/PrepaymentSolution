namespace Esvika.PrepaymentSolution;

using Microsoft.Sales.Document;
using Microsoft.Sales.History;

page 60102 "ESV PP Allocations"
{
    CaptionML = ENU = 'Payment Allocations', ETI = 'Makse jaotused';
    PageType = ListPart;
    SourceTable = "ESV PP Allocation";
    ApplicationArea = All;
    InsertAllowed = false;
    DeleteAllowed = true;
    layout
    {
        area(Content)
        {
            repeater(Allocations)
            {
                field(DocumentType; Rec."Document Type") { ApplicationArea = All; Editable = false; ToolTip = 'Specifies whether the reference identifies an order, invoice or credit memo.'; }
                field(DocumentNo; Rec."Document No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Specifies the exact document reference. Open the referenced document to verify the payment allocation.';
                    trigger OnDrillDown()
                    var
                        SalesHeader: Record "Sales Header";
                        Invoice: Record "Sales Invoice Header";
                        Credit: Record "Sales Cr.Memo Header";
                    begin
                        case Rec."Document Type" of
                            Rec."Document Type"::Order:
                                begin
                                    SalesHeader.Get(SalesHeader."Document Type"::Order, Rec."Document No.");
                                    Page.RunModal(Page::"Sales Order", SalesHeader);
                                end;
                            Rec."Document Type"::Invoice:
                                begin
                                    Invoice.Get(Rec."Document No.");
                                    Page.RunModal(Page::"Posted Sales Invoice", Invoice);
                                end;
                            Rec."Document Type"::"Credit Memo":
                                begin
                                    Credit.Get(Rec."Document No.");
                                    Page.RunModal(Page::"Posted Sales Credit Memo", Credit);
                                end;
                        end;
                    end;
                }
                field(ManuallyAdded; Rec."Manually Added")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Specifies that the document was added manually. It is retained when references are detected again.';
                }
                field(Customer; Rec."Customer No.") { ApplicationArea = All; Editable = false; ToolTip = 'Specifies the billing customer whose documents can receive this payment.'; }
                field(OpenAmount; Rec."Open Amount") { ApplicationArea = All; Editable = false; ToolTip = 'Specifies the available amount found when the document was last detected or recalculated.'; }
                field(Amount; Rec.Amount) { ApplicationArea = All; Editable = IsDraft; ToolTip = 'Specifies the amount allocated on this row, in the document currency.'; }
                field(CreditTarget; Rec."Credit Target Invoice No.") { ApplicationArea = All; Editable = IsDraft; ToolTip = 'Specifies which invoice referenced in this payment receives the credit memo.'; }
                field(AppliedAmount; Rec."Applied Amount") { ApplicationArea = All; Editable = false; ToolTip = 'Specifies the amount already applied through standard customer ledger entry applications.'; }
                field(PaymentEntry; Rec."Payment Entry No.") { ApplicationArea = All; Editable = false; ToolTip = 'Specifies the posted customer payment entry funding this allocation.'; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(AddDocument)
            {
                CaptionML = ENU = 'Add Document', ETI = 'Lisa dokument';
                ApplicationArea = All;
                Image = NewDocument;
                Enabled = IsDraft;
                ToolTip = 'Select orders, invoices or credit memos for the payment and preview the allocation before adding them.';
                trigger OnAction()
                var
                    Plan: Record "ESV PP Payment Plan";
                    Mgt: Codeunit "ESV PP Allocation Mgt.";
                    Picker: Page "ESV PP Document Picker";
                    DocumentType: Enum "ESV PP Document Type";
                    DocumentNos: List of [Code[20]];
                begin
                    Plan.Get(Rec."Plan ID");
                    Plan.TestField(Status, Plan.Status::Draft);
                    case StrMenu(StrSubstNo('%1,%2,%3', DocumentType::Order, DocumentType::Invoice, DocumentType::"Credit Memo"),
                        Rec."Document Type".AsInteger() + 1, SelectDocumentTypeLbl)
                    of
                        0:
                            exit;
                        1:
                            DocumentType := DocumentType::Order;
                        2:
                            DocumentType := DocumentType::Invoice;
                        3:
                            DocumentType := DocumentType::"Credit Memo";
                    end;
                    CurrPage.SaveRecord();
                    Picker.SetPlan(Plan, DocumentType);
                    Picker.RunModal();
                    DocumentNos := Picker.GetConfirmedDocuments();
                    if DocumentNos.Count() = 0 then
                        exit;
                    Mgt.AddDocuments(Plan.ID, DocumentType, DocumentNos);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Plan: Record "ESV PP Payment Plan";
    begin
        Plan.Get(Rec."Plan ID");
        IsDraft := Plan.Status = Plan.Status::Draft;
    end;

    var
        IsDraft: Boolean;
        SelectDocumentTypeLbl: Label 'Choose the document type to add.';
}
