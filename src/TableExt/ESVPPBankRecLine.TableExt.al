namespace Esvika.PrepaymentSolution;

using Microsoft.Bank.Reconciliation;

tableextension 60103 "ESV PP Bank Rec. Line" extends "Bank Acc. Reconciliation Line"
{
    fields
    {
        field(60100; "ESV PP Documents"; Text[2048])
        {
            CaptionML = ENU = 'Allocation Documents', ETI = 'Jaotuse dokumendid';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(60101; "ESV PP Status"; Enum "ESV PP Journal Status")
        {
            CaptionML = ENU = 'Allocation Status', ETI = 'Jaotuse staatus';
            DataClassification = CustomerContent;
            Editable = false;
        }
    }
}
