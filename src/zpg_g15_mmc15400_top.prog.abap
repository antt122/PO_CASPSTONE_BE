SELECTION-SCREEN FUNCTION KEY 1.
SELECTION-SCREEN FUNCTION KEY 2.
TABLES: sscrfields.

DATA: gv_comp_code TYPE bukrs,
      gv_purch_org TYPE ekorg.

CONSTANTS: gc_tcode TYPE tcode VALUE 'ZMMC15400'.
CONSTANTS: gc_mem_id TYPE char20 VALUE 'ZMM15400_PO_COUNT'.
SELECTION-SCREEN BEGIN OF BLOCK bl1 WITH FRAME.
  PARAMETERS   :  p_file  TYPE rlgrap-filename.
  PARAMETERS   :  rb_new   DEFAULT 'X' MODIF ID rh NO-DISPLAY.

  PARAMETERS   :  p_test TYPE char1 AS CHECKBOX DEFAULT 'X'.
SELECTION-SCREEN END OF BLOCK bl1.

TYPES: BEGIN OF gty_up_header,
         row_idx   TYPE i,
         po_id     TYPE string,
         doc_type  TYPE string,
         vendor    TYPE string,
         pur_group TYPE string,
         currency  TYPE string,
       END OF gty_up_header.

TYPES: BEGIN OF gty_up_item,
         row_idx       TYPE i,
         po_id         TYPE string,
         po_item       TYPE string,
         item_cat      TYPE string,
         material      TYPE string,
         quantity      TYPE string,
         net_price     TYPE string,
         delivery_date TYPE string,
         plant         TYPE string,
         stge_loc      TYPE string,
       END OF gty_up_item.

TYPES: BEGIN OF gty_import,
         excel_row     TYPE string,
         status_icon   TYPE char4,   " Traffic light
         messages      TYPE char50,  " 'Click to view errors'
         log           TYPE string,  " Log
         po_id         TYPE string,  " PO ID (from header and item)
         po_number     TYPE char10,
         doc_type      TYPE string,  " Document type (from header)
         vendor        TYPE string,  " Vendor (from header)
         pur_group     TYPE string,  " Purchasing group (from header)
         currency      TYPE string,  " Currency (from header)

         po_item       TYPE string,
         item_cat      TYPE string,
         material      TYPE string,  " Material (from item)
         short_text    TYPE string,  " Short text (from item)
         quantity      TYPE string,
         unit          TYPE string,
         net_price     TYPE string,

         delivery_date TYPE string,
         plant         TYPE string,  " Plant (from item)
         stge_loc      TYPE string,  " Storage location (from item)

       END OF gty_import.

TYPES: BEGIN OF gty_alv.
INCLUDE TYPE gty_import.
TYPES: cell_color TYPE lvc_t_scol,
END OF gty_alv.

TYPES: BEGIN OF gty_log,
         po_id   TYPE string,
         po_item TYPE string,
         message TYPE char255,
       END OF gty_log.

DATA: gt_import TYPE TABLE OF gty_alv,
      gt_log    TYPE TABLE OF gty_log,
      go_dyndoc TYPE REF TO cl_dd_document.

CLASS lcl_falv DEFINITION INHERITING FROM zcl_falv.
  PUBLIC SECTION.
  PROTECTED SECTION.
    METHODS evf_toolbar REDEFINITION.
    METHODS evf_user_command REDEFINITION.
    METHODS evf_top_of_page REDEFINITION.
    METHODS evf_hotspot_click REDEFINITION.
  PRIVATE SECTION.

ENDCLASS.
