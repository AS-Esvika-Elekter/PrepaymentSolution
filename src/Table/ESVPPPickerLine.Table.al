namespace Esvika.PrepaymentSolution;

table 60104 "ESV PP Picker Line"
{
    TableType = Temporary;
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Document No."; Code[20]) { CaptionML = ENU = 'Document No.', ETI = 'Dokumendi nr'; }
        field(2; Selected; Boolean) { CaptionML = ENU = 'Selected', ETI = 'Valitud'; }
        field(3; "Document Date"; Date) { CaptionML = ENU = 'Document Date', ETI = 'Dokumendi kuupäev'; }
        field(4; "External Document No."; Code[35]) { CaptionML = ENU = 'External Document No.', ETI = 'Väline dokumendi nr'; }
        field(5; "Open Amount"; Decimal) { CaptionML = ENU = 'Available Amount', ETI = 'Vaba summa'; }
        field(6; "Suggested Amount"; Decimal) { CaptionML = ENU = 'Suggested Amount', ETI = 'Seotav summa'; }
        field(7; "Target Invoice No."; Code[20]) { CaptionML = ENU = 'Target Invoice No.', ETI = 'Kreedit sihtarve nr'; }
    }

    keys
    {
        key(PK; "Document No.") { Clustered = true; }
    }
}
