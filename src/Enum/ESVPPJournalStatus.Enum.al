namespace Esvika.PrepaymentSolution;

enum 60102 "ESV PP Journal Status"
{
    Extensible = false;
    value(0; " ") { Caption = ' '; }
    value(1; Draft) { CaptionML = ENU = 'Draft', ETI = 'Mustand'; }
    value(2; Approved) { CaptionML = ENU = 'Approved', ETI = 'Kinnitatud'; }
    value(3; Posted) { CaptionML = ENU = 'Posted', ETI = 'Konteeritud'; }
    value(4; Cancelled) { CaptionML = ENU = 'Cancelled', ETI = 'Tühistatud'; }
}
