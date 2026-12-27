// Made by make_board.py and make_practice.py, do not edit. How every text and box looks at first:
// kind, name, then style, colour and text, or colour, corners and edge.
namespace TFMGELooks
{
    FString Of(const FString&in Widget)
    {
        FString Rows;
        if (Widget == "WBP_Keys")
        {
            Rows += "T~KeysHead~SA20~Y100~\nT~KeysScore~SA32~W100~\nT~KeysVersus~SO20B~W100~\nT~KeysDevice~SO16~W50~\nT~KeysGoal~SO16~W75~\nT~KeysGun~SO16B~W75~\nB~KeysRule~W10~0~\nT~Key0~SO16B~K100~F2\nB~Key0CapBack~W90~2~\nT~Meaning0~SO16~W100~Previous spot\nT~Key1~SO16B~K100~F3\nB~Key1CapBack~W90~2~\nT~Meaning1~SO16~W100~Next spot\nB~KeysBack~K50~2~\n";
        }
        return Rows;
    }
}
