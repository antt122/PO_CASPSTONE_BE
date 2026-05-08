REPORT zpg_g15_mmc15400.


INCLUDE zpg_g15_mmc15400_top.
INCLUDE zpg_g15_mmc15400_f01.
Include ztemplate_include.

INITIALIZATION.
  PERFORM init.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_file.
  PERFORM validate_file USING p_file.

AT SELECTION-SCREEN.
  PERFORM event_command.

START-OF-SELECTION.
  PERFORM get_data.
  PERFORM display_alv.
