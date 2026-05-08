FORM init .
  DATA ls_functxt TYPE smp_dyntxt.
  DATA: lt_exbut  TYPE STANDARD TABLE OF sy-ucomm WITH DEFAULT KEY.

  CLEAR ls_functxt.
  ls_functxt-icon_text  = TEXT-007.
  ls_functxt-icon_id    = '@49@'.
  ls_functxt-quickinfo = TEXT-007.
  sscrfields-functxt_01 = ls_functxt.

  CLEAR ls_functxt.
  ls_functxt-icon_text  = TEXT-008.
  ls_functxt-icon_id    = '@C1@'.
  ls_functxt-quickinfo = TEXT-008.
  sscrfields-functxt_02 = ls_functxt.

  CALL FUNCTION 'RS_SET_SELSCREEN_STATUS'
    EXPORTING
      p_status  = sy-pfkey
    TABLES
      p_exclude = lt_exbut.

  SELECT * FROM tvarvc
    INTO TABLE @DATA(lt_g15)
    WHERE name LIKE '%ZG15%'.
  SORT lt_g15 BY name.
  READ TABLE lt_g15 INTO DATA(ls_g15_comp) WITH KEY name = 'ZG15_COMP_CODE'.
  IF sy-subrc = 0.
    gv_comp_code = ls_g15_comp-low.
  ENDIF.
  READ TABLE lt_g15 INTO DATA(ls_g15_pur) WITH KEY name = 'ZG15_PUR_ORG'.
  IF sy-subrc = 0.
    gv_purch_org = ls_g15_pur-low.
  ENDIF.
ENDFORM.

FORM validate_file USING f_file.
  CALL FUNCTION 'KD_GET_FILENAME_ON_F4'
    CHANGING
      file_name     = f_file
    EXCEPTIONS
      mask_too_long = 1
      OTHERS        = 2.

  IF sy-subrc <> 0.
    MESSAGE s037(zmmc15400) DISPLAY LIKE 'E'.
  ENDIF.
ENDFORM.

FORM event_command .
  CASE sscrfields-ucomm.
    WHEN 'FC01'.
      PERFORM download_template_ult.
    WHEN 'FC02'.
      PERFORM redirect_to_guideline.
  ENDCASE.
ENDFORM.

FORM get_data .
  TYPES: BEGIN OF lty_po_count,
           po_id TYPE string,
           count TYPE i,
         END OF lty_po_count.
  DATA: lt_count TYPE STANDARD TABLE OF lty_po_count
           WITH NON-UNIQUE KEY po_id.
  DATA: lv_h1 TYPE string,
        lv_h2 TYPE string,
        lv_h3 TYPE string,
        lv_h4 TYPE string,
        lv_h5 TYPE string.
  DATA: lv_filename TYPE string,
        lv_len      TYPE i.
  lv_filename = p_file.

  IF lv_filename IS INITIAL.
    MESSAGE i036(zmmc15400) DISPLAY LIKE 'E'.
    LEAVE LIST-PROCESSING.
    RETURN.
  ENDIF.

  TRANSLATE lv_filename TO UPPER CASE.

  lv_len = strlen( lv_filename ).

  IF lv_len < 5.
    MESSAGE i006(zmmc15400) DISPLAY LIKE 'E'.
    LEAVE LIST-PROCESSING.
    RETURN.
  ENDIF.
  DATA(lv_extension) = substring( val = lv_filename off = lv_len - 5 len = 5 ).

  IF lv_extension <> '.XLSX'.
    MESSAGE i007(zmmc15400) DISPLAY LIKE 'E'.
    LEAVE LIST-PROCESSING.
    RETURN.
  ENDIF.
  TRY.
      DATA(lo_reader)   = CAST zif_excel_reader( NEW zcl_excel_reader_2007( ) ).
      DATA(lo_excel)    = lo_reader->load_file( p_file ).
      DATA(lo_worksheet1) = lo_excel->get_worksheet_by_index( iv_index = 1 ).
      DATA(lv_max_row_sheet1)  = lo_worksheet1->get_highest_row( ).
      DATA(lo_worksheet2) = lo_excel->get_worksheet_by_index( iv_index = 2 ).
      DATA(lv_max_row_sheet2)  = lo_worksheet2->get_highest_row( ).
    CATCH zcx_excel INTO DATA(lx_excel_outer).
      MESSAGE i020(zmmc15400) WITH lx_excel_outer->get_text( ).
      LEAVE LIST-PROCESSING.
      RETURN.
  ENDTRY.
  TRY.
      lo_worksheet1->get_cell( EXPORTING ip_column = '1' ip_row = 2 IMPORTING ep_value = lv_h1 ).
      lo_worksheet1->get_cell( EXPORTING ip_column = '2' ip_row = 2 IMPORTING ep_value = lv_h2 ).
      lo_worksheet1->get_cell( EXPORTING ip_column = '3' ip_row = 2 IMPORTING ep_value = lv_h3 ).
      lo_worksheet1->get_cell( EXPORTING ip_column = '4' ip_row = 2 IMPORTING ep_value = lv_h4 ).
      lo_worksheet1->get_cell( EXPORTING ip_column = '5' ip_row = 2 IMPORTING ep_value = lv_h5 ).
    CATCH zcx_excel INTO DATA(lx_excel_tpl).
      MESSAGE s021(zmmc15400) WITH lx_excel_tpl->get_text( ) DISPLAY LIKE 'E'.
      EXIT.
  ENDTRY.
  TRANSLATE: lv_h1 TO UPPER CASE,
             lv_h2 TO UPPER CASE,
             lv_h3 TO UPPER CASE,
             lv_h4 TO UPPER CASE,
             lv_h5 TO UPPER CASE.
  CONDENSE: lv_h1,
            lv_h2,
            lv_h3,
            lv_h4,
            lv_h5.

  IF lv_h1 <> 'PO TECHNICAL NUMBER'
  OR lv_h2 <> 'DOCUMENT TYPE'
  OR lv_h3 <> 'SUPPLIER'
  OR lv_h4 <> 'PURCHASING GROUP'
  OR lv_h5 <> 'CURRENCY'.
    MESSAGE i007(zmmc15400) DISPLAY LIKE 'E'.
    LEAVE LIST-PROCESSING.
    RETURN.
  ENDIF.

  DATA: lv_row    TYPE int4 VALUE 6,
        ls_import TYPE gty_alv,
        lt_header TYPE STANDARD TABLE OF gty_up_header,
        ls_header TYPE gty_up_header,
        lt_item   TYPE STANDARD TABLE OF gty_up_item,
        ls_item   TYPE gty_up_item,
        lv_count  TYPE int4.

  WHILE lv_row LE lv_max_row_sheet1.
    CLEAR ls_header.
    TRY.
        lo_worksheet1->get_cell( EXPORTING ip_column = '1' ip_row = lv_row IMPORTING ep_value = ls_header-po_id ).
        lo_worksheet1->get_cell( EXPORTING ip_column = '2' ip_row = lv_row IMPORTING ep_value = ls_header-doc_type ).
        lo_worksheet1->get_cell( EXPORTING ip_column = '3' ip_row = lv_row IMPORTING ep_value = ls_header-vendor ).
        lo_worksheet1->get_cell( EXPORTING ip_column = '4' ip_row = lv_row IMPORTING ep_value = ls_header-pur_group ).
        CONDENSE ls_header-pur_group.
        lo_worksheet1->get_cell( EXPORTING ip_column = '5' ip_row = lv_row IMPORTING ep_value = ls_header-currency ).

        ADD 1 TO lv_row.
        IF ls_header IS NOT INITIAL .
          ls_header-row_idx = lv_row - 1.
          APPEND ls_header TO lt_header.
        ENDIF.
      CATCH zcx_excel INTO DATA(lx_excel).
        MESSAGE i022(zmmc15400) WITH lv_row lx_excel->get_text( ) DISPLAY LIKE 'E'.
        LEAVE LIST-PROCESSING.
        RETURN.
    ENDTRY.
  ENDWHILE.

  CLEAR lv_row. lv_row = 6.

  WHILE lv_row LE lv_max_row_sheet2.
    CLEAR ls_item.
    TRY.
        lo_worksheet2->get_cell( EXPORTING ip_column = '1' ip_row = lv_row IMPORTING ep_value = ls_item-po_id ).
        lo_worksheet2->get_cell( EXPORTING ip_column = '2' ip_row = lv_row IMPORTING ep_value = ls_item-po_item ).
        lo_worksheet2->get_cell( EXPORTING ip_column = '3' ip_row = lv_row IMPORTING ep_value = ls_item-item_cat ).
        lo_worksheet2->get_cell( EXPORTING ip_column = '4' ip_row = lv_row IMPORTING ep_value = ls_item-material ).
        lo_worksheet2->get_cell( EXPORTING ip_column = '5' ip_row = lv_row IMPORTING ep_value = ls_item-quantity ).
        lo_worksheet2->get_cell( EXPORTING ip_column = '6' ip_row = lv_row IMPORTING ep_value = ls_item-net_price ).
        lo_worksheet2->get_cell( EXPORTING ip_column = '7' ip_row = lv_row IMPORTING ep_value = ls_item-delivery_date ).
        lo_worksheet2->get_cell( EXPORTING ip_column = '8' ip_row = lv_row IMPORTING ep_value = ls_item-plant ).
        lo_worksheet2->get_cell( EXPORTING ip_column = '9' ip_row = lv_row IMPORTING ep_value = ls_item-stge_loc ).

        ADD 1 TO lv_row.
        IF ls_item IS NOT INITIAL.
          ls_item-row_idx = lv_row - 1.
          APPEND ls_item TO lt_item.
        ENDIF.
      CATCH zcx_excel INTO DATA(lx_excel2).
        MESSAGE i022(zmmc15400) WITH lv_row lx_excel2->get_text( ) DISPLAY LIKE 'E'.
        LEAVE LIST-PROCESSING.
        RETURN.
    ENDTRY.
  ENDWHILE.

  CLEAR: ls_item, ls_header.
  LOOP AT lt_header INTO ls_header.
    READ TABLE lt_count WITH KEY po_id = ls_header-po_id ASSIGNING FIELD-SYMBOL(<fs_count>).
    IF sy-subrc = 0.
      <fs_count>-count = <fs_count>-count + 1.
    ELSE.
      APPEND VALUE #( po_id = ls_header-po_id count = 1 ) TO lt_count.
    ENDIF.
  ENDLOOP.

  EXPORT lt_count = lt_count TO MEMORY ID gc_mem_id.

  CLEAR: ls_item, ls_header.
  SORT lt_header BY po_id.
  SORT lt_item BY po_id po_item.

  LOOP AT lt_item INTO ls_item.
    CLEAR ls_import.
    MOVE-CORRESPONDING ls_item TO ls_import.
    READ TABLE lt_header INTO ls_header WITH KEY po_id = ls_item-po_id BINARY SEARCH.
    IF sy-subrc = 0.
      MOVE-CORRESPONDING ls_header TO ls_import.
      MESSAGE i023(zmmc15400) WITH ls_header-row_idx ls_item-row_idx INTO ls_import-excel_row.
    ELSE.
      MESSAGE i024(zmmc15400) WITH ls_item-row_idx INTO ls_import-excel_row.
    ENDIF.
    APPEND ls_import TO gt_import.
  ENDLOOP.
  " soi cái mã PO này có trong bang item ko, ko can lay data ra ton RAM
  LOOP AT lt_header INTO ls_header.
    READ TABLE lt_item TRANSPORTING NO FIELDS WITH KEY po_id = ls_header-po_id BINARY SEARCH.
    IF sy-subrc <> 0.
      CLEAR ls_import.
      MOVE-CORRESPONDING ls_header TO ls_import.
      MESSAGE i025(zmmc15400) WITH ls_header-row_idx INTO ls_import-excel_row.
      APPEND ls_import TO gt_import.
    ENDIF.
  ENDLOOP.
  IF lines( gt_import ) = 0.  " dem tong so dong
    MESSAGE i008(zmmc15400) DISPLAY LIKE 'E'.
    LEAVE LIST-PROCESSING.
  ENDIF.

  SORT gt_import BY po_id po_item.
ENDFORM.

FORM validate_import_data.
  DATA: lv_msg TYPE string.

  DATA: lt_errors        TYPE TABLE OF string,
        ls_import        TYPE gty_alv,
        ls_log           TYPE gty_log,
        lt_import_errors TYPE STANDARD TABLE OF gty_alv.
  DATA: lv_doc_type      TYPE bsart,
        lv_vendor        TYPE lifnr,
        lv_delivery_date TYPE eindt.

  " User nhap 2 dong y chang nhau trong excel
  TYPES: BEGIN OF lty_dup_check,
           po_id         TYPE string,
           material      TYPE string,
           quantity      TYPE string,
           net_price     TYPE string,
           plant         TYPE string,
           stge_loc      TYPE string,
           delivery_date TYPE string,
         END OF lty_dup_check.
  DATA: lt_dup_chk TYPE HASHED TABLE OF lty_dup_check
                   WITH UNIQUE KEY po_id material quantity net_price plant stge_loc delivery_date.

  " Bang check dup PO Line Item
  TYPES: BEGIN OF lty_item_dup,
           po_id   TYPE string,
           po_item TYPE string,
         END OF lty_item_dup.
  DATA: lt_item_dup TYPE HASHED TABLE OF lty_item_dup WITH UNIQUE KEY po_id po_item.

  " Lay ket qua dem o memory id ra de ctrinh ko can duyet lai excel
  TYPES: BEGIN OF lty_po_count,
           po_id TYPE string,
           count TYPE i,
         END OF lty_po_count.
  DATA: lt_count TYPE STANDARD TABLE OF lty_po_count WITH NON-UNIQUE KEY po_id.

  IMPORT lt_count = lt_count FROM MEMORY ID gc_mem_id.
  CLEAR gt_log.

  " Gom cac cap du lieu lai voi nhau de check (mat in plant) (plant in storage loc)
  TYPES: BEGIN OF ty_mat_plant,
           matnr TYPE matnr,
           werks TYPE werks_d,
         END OF ty_mat_plant.
  TYPES: BEGIN OF ty_plant_loc,
           werks TYPE werks_d,
           lgort TYPE lgort_d,
         END OF ty_plant_loc.

  " 9 bang voi key -> lay data tu excel
  DATA: lt_item_cat    TYPE TABLE OF pstyp,
        lt_doc_type_k  TYPE TABLE OF bsart,
        lt_vendor_k    TYPE TABLE OF lifnr,
        lt_pur_grp_k   TYPE TABLE OF ekgrp,
        lt_curr_k      TYPE TABLE OF waers,
        lt_plant_k     TYPE TABLE OF werks_d,
        lt_mat_k       TYPE TABLE OF matnr,
        lt_mat_plant_k TYPE TABLE OF ty_mat_plant,
        lt_plant_loc_k TYPE TABLE OF ty_plant_loc.

  " Quet bang data, nhet du lieu do vao cac bang tuong ung
  LOOP AT gt_import INTO ls_import.
    IF ls_import-item_cat IS NOT INITIAL.
      APPEND ls_import-item_cat TO lt_item_cat.
    ENDIF.
    IF ls_import-doc_type IS NOT INITIAL.
      APPEND ls_import-doc_type TO lt_doc_type_k.
    ENDIF.
    " func ep kieu them so 0 vao truoc supplier chuan SAP
    IF ls_import-vendor IS NOT INITIAL.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = ls_import-vendor IMPORTING output = lv_vendor.
      APPEND lv_vendor TO lt_vendor_k.
    ENDIF.
    IF ls_import-pur_group IS NOT INITIAL.
      APPEND ls_import-pur_group TO lt_pur_grp_k.
    ENDIF.
    IF ls_import-currency IS NOT INITIAL.
      APPEND ls_import-currency TO lt_curr_k.
    ENDIF.
    IF ls_import-plant IS NOT INITIAL.
      APPEND ls_import-plant TO lt_plant_k.
    ENDIF.
    " tuong tu supplier ep kieu material
    IF ls_import-material IS NOT INITIAL.
      DATA: lv_matnr_ext TYPE matnr.
      CALL FUNCTION 'CONVERSION_EXIT_MATN5_INPUT' EXPORTING input = ls_import-material IMPORTING output = lv_matnr_ext EXCEPTIONS OTHERS = 2.
      IF sy-subrc = 0.
        APPEND lv_matnr_ext TO lt_mat_k.
        IF ls_import-plant IS NOT INITIAL.   " ghep plant + mat de check
          APPEND VALUE #( matnr = lv_matnr_ext werks = ls_import-plant ) TO lt_mat_plant_k.
        ENDIF.
      ENDIF.
    ENDIF.
    IF ls_import-stge_loc IS NOT INITIAL AND ls_import-plant IS NOT INITIAL.    " plant + storage loc
      APPEND VALUE #( werks = ls_import-plant lgort = ls_import-stge_loc ) TO lt_plant_loc_k.
    ENDIF.
  ENDLOOP.


  " sap xep va xoa nhung dong lien ke giong nhau
  SORT: lt_item_cat, lt_doc_type_k, lt_vendor_k, lt_pur_grp_k, lt_curr_k, lt_plant_k, lt_mat_k, lt_mat_plant_k, lt_plant_loc_k.
  DELETE ADJACENT DUPLICATES FROM: lt_item_cat, lt_doc_type_k, lt_vendor_k, lt_pur_grp_k, lt_curr_k, lt_plant_k, lt_mat_k, lt_mat_plant_k, lt_plant_loc_k.

  " SELECT FOR ALL ENTRIES (MỘT LẦN KÉO DATA LÊN HASHED TABLE), chi khai bao nhung cot can thiet trong tung bang
  TYPES: BEGIN OF ty_t163y, epstp TYPE pstyp, END OF ty_t163y,
         BEGIN OF ty_t161,  bsart TYPE bsart, END OF ty_t161,
           BEGIN OF ty_lfa1,  lifnr TYPE lifnr, END OF ty_lfa1,
             BEGIN OF ty_t024,  ekgrp TYPE ekgrp, END OF ty_t024,
               BEGIN OF ty_tcurc, waers TYPE waers, END OF ty_tcurc,
                 BEGIN OF ty_t001w, werks TYPE werks_d, END OF ty_t001w,
                   BEGIN OF ty_mara,  matnr TYPE matnr, bstme TYPE bstme, meins TYPE meins, END OF ty_mara,
                     BEGIN OF ty_makt,  matnr TYPE matnr, maktx TYPE maktx, END OF ty_makt,
                       BEGIN OF ty_marc,  matnr TYPE matnr, werks TYPE werks_d, END OF ty_marc,
                         BEGIN OF ty_t001l, werks TYPE werks_d, lgort TYPE lgort_d, END OF ty_t001l.

  " khai bao cac hashed table kem unique key
  DATA: lth_t163y TYPE HASHED TABLE OF ty_t163y WITH UNIQUE KEY epstp,
        lth_t161  TYPE HASHED TABLE OF ty_t161 WITH UNIQUE KEY bsart,
        lth_lfa1  TYPE HASHED TABLE OF ty_lfa1 WITH UNIQUE KEY lifnr,
        lth_t024  TYPE HASHED TABLE OF ty_t024 WITH UNIQUE KEY ekgrp,
        lth_tcurc TYPE HASHED TABLE OF ty_tcurc WITH UNIQUE KEY waers,
        lth_t001w TYPE HASHED TABLE OF ty_t001w WITH UNIQUE KEY werks,
        lth_mara  TYPE HASHED TABLE OF ty_mara WITH UNIQUE KEY matnr,
        lth_makt  TYPE HASHED TABLE OF ty_makt WITH UNIQUE KEY matnr,
        lth_marc  TYPE HASHED TABLE OF ty_marc WITH UNIQUE KEY matnr werks,
        lth_t001l TYPE HASHED TABLE OF ty_t001l WITH UNIQUE KEY werks lgort.


  "mang data da dc sort + clean o tren di check -> oke thi do vao bang
  IF lt_item_cat IS NOT INITIAL.
    SELECT epstp FROM t163y INTO TABLE lth_t163y FOR ALL ENTRIES IN lt_item_cat WHERE spras = sy-langu AND epstp = lt_item_cat-table_line.
  ENDIF.
  IF lt_doc_type_k IS NOT INITIAL.
    SELECT bsart FROM t161 INTO TABLE lth_t161 FOR ALL ENTRIES IN lt_doc_type_k WHERE bsart = lt_doc_type_k-table_line.
  ENDIF.
  IF lt_vendor_k IS NOT INITIAL.
    SELECT lifnr FROM lfa1 INTO TABLE lth_lfa1 FOR ALL ENTRIES IN lt_vendor_k WHERE lifnr = lt_vendor_k-table_line.
  ENDIF.
  IF lt_pur_grp_k IS NOT INITIAL.
    SELECT ekgrp FROM t024 INTO TABLE lth_t024 FOR ALL ENTRIES IN lt_pur_grp_k WHERE ekgrp = lt_pur_grp_k-table_line.
  ENDIF.
  IF lt_curr_k IS NOT INITIAL.
    SELECT waers FROM tcurc INTO TABLE lth_tcurc FOR ALL ENTRIES IN lt_curr_k WHERE waers = lt_curr_k-table_line.
  ENDIF.
  IF lt_plant_k IS NOT INITIAL.
    SELECT werks FROM t001w INTO TABLE lth_t001w FOR ALL ENTRIES IN lt_plant_k WHERE werks = lt_plant_k-table_line.
  ENDIF.
  IF lt_mat_k IS NOT INITIAL.
    SELECT matnr bstme meins FROM mara INTO TABLE lth_mara FOR ALL ENTRIES IN lt_mat_k WHERE matnr = lt_mat_k-table_line.
    SELECT matnr maktx FROM makt INTO TABLE lth_makt FOR ALL ENTRIES IN lt_mat_k WHERE matnr = lt_mat_k-table_line AND spras = sy-langu.
  ENDIF.
  IF lt_mat_plant_k IS NOT INITIAL.
    SELECT matnr werks FROM marc INTO TABLE lth_marc FOR ALL ENTRIES IN lt_mat_plant_k WHERE matnr = lt_mat_plant_k-matnr AND werks = lt_mat_plant_k-werks.
  ENDIF.
  IF lt_plant_loc_k IS NOT INITIAL.
    SELECT werks lgort FROM t001l INTO TABLE lth_t001l FOR ALL ENTRIES IN lt_plant_loc_k WHERE werks = lt_plant_loc_k-werks AND lgort = lt_plant_loc_k-lgort.
  ENDIF.

  " handle loi
  LOOP AT gt_import INTO ls_import.
    CLEAR lt_errors.

    " BẪY LỖI DUPLICATE
    IF ls_import-po_id IS NOT INITIAL AND ls_import-material IS NOT INITIAL.
      DATA(ls_dup) = VALUE lty_dup_check(
        po_id         = ls_import-po_id
        material      = ls_import-material
        quantity      = ls_import-quantity
        net_price     = ls_import-net_price
        plant         = ls_import-plant
        stge_loc      = ls_import-stge_loc
        delivery_date = ls_import-delivery_date
      ).

      INSERT ls_dup INTO TABLE lt_dup_chk.
      IF sy-subrc <> 0.
        MESSAGE e037(zmmc15400) INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ENDIF.
    ENDIF.
    " Po Line Item
    IF ls_import-po_id IS NOT INITIAL AND ls_import-po_item IS NOT INITIAL.
      DATA(ls_chk_item) = VALUE lty_item_dup(
        po_id   = ls_import-po_id
        po_item = ls_import-po_item
      ).
      INSERT ls_chk_item INTO TABLE lt_item_dup.
      IF sy-subrc <> 0.
        MESSAGE e038(zmmc15400) INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ENDIF.
    ENDIF.

    IF ( ls_import-doc_type IS INITIAL AND ls_import-vendor IS INITIAL AND ls_import-pur_group IS INITIAL )
      OR ( ls_import-po_item IS INITIAL AND ls_import-quantity IS INITIAL ).
      MESSAGE e012(zmmc15400) INTO lv_msg.
      APPEND lv_msg TO lt_errors.
    ENDIF.

    IF ls_import-po_id IS INITIAL.
      MESSAGE e013(zmmc15400) WITH TEXT-031 INTO lv_msg.
      APPEND lv_msg TO lt_errors.
    ELSE.
      READ TABLE lt_count INTO DATA(ls_count) WITH KEY po_id = ls_import-po_id.
      IF sy-subrc = 0 AND ls_count-count > 1.
        MESSAGE s035(zmmc15400) WITH ls_import-po_id ls_count-count INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ENDIF.
    ENDIF.

    IF ls_import-doc_type IS INITIAL.
      MESSAGE e013(zmmc15400) WITH TEXT-032 INTO lv_msg.
      APPEND lv_msg TO lt_errors.
    ENDIF.

    IF ls_import-vendor IS INITIAL.
      MESSAGE e013(zmmc15400) WITH TEXT-019 INTO lv_msg.
      APPEND lv_msg TO lt_errors.
    ENDIF.

    IF ls_import-pur_group IS INITIAL.
      MESSAGE e013(zmmc15400) WITH TEXT-033 INTO lv_msg.
      APPEND lv_msg TO lt_errors.
    ENDIF.

    IF strlen( ls_import-po_id ) > 10.
      MESSAGE e026(zmmc15400) INTO lv_msg.
      APPEND lv_msg TO lt_errors.
    ENDIF.

    IF rb_new = abap_true.
      IF ls_import-quantity IS INITIAL.
        MESSAGE e013(zmmc15400) WITH TEXT-034 INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ELSE.
        TRY.
            DATA(lv_qty_check) = CONV f( ls_import-quantity ).
            IF lv_qty_check <= 0.
              MESSAGE e016(zmmc15400) INTO lv_msg.
              APPEND lv_msg TO lt_errors.
            ENDIF.
          CATCH cx_root.
        ENDTRY.
      ENDIF.

      IF ls_import-po_item IS INITIAL.
        MESSAGE e013(zmmc15400) WITH TEXT-022 INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ENDIF.

      IF ls_import-material IS INITIAL.
        MESSAGE e013(zmmc15400) WITH TEXT-024 INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ENDIF.

      IF ls_import-item_cat IS NOT INITIAL.
        READ TABLE lth_t163y TRANSPORTING NO FIELDS WITH TABLE KEY epstp = ls_import-item_cat.
        IF sy-subrc <> 0.
          MESSAGE e014(zmmc15400) WITH TEXT-023 INTO lv_msg.
          APPEND lv_msg TO lt_errors.
        ENDIF.
      ENDIF.

      IF ls_import-plant IS INITIAL.
        MESSAGE e013(zmmc15400) WITH TEXT-029 INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ENDIF.

      IF ls_import-doc_type IS NOT INITIAL.
        READ TABLE lth_t161 TRANSPORTING NO FIELDS WITH TABLE KEY bsart = ls_import-doc_type.
        IF sy-subrc <> 0.
          MESSAGE e014(zmmc15400) WITH TEXT-032 INTO lv_msg.
          APPEND lv_msg TO lt_errors.
        ELSE.
          IF ls_import-doc_type <> 'ZDPO' AND ls_import-doc_type <> 'ZIPO'.
            MESSAGE e017(zmmc15400) INTO lv_msg.
            APPEND lv_msg TO lt_errors.
          ENDIF.
        ENDIF.
      ENDIF.

      IF ls_import-vendor IS NOT INITIAL.
        CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = ls_import-vendor IMPORTING output = lv_vendor.
        READ TABLE lth_lfa1 TRANSPORTING NO FIELDS WITH TABLE KEY lifnr = lv_vendor.
        IF sy-subrc <> 0.
          MESSAGE e014(zmmc15400) WITH TEXT-019 INTO lv_msg.
          APPEND lv_msg TO lt_errors.
        ENDIF.
        CLEAR: lv_vendor.
      ENDIF.

      IF ls_import-pur_group IS NOT INITIAL.
        READ TABLE lth_t024 TRANSPORTING NO FIELDS WITH TABLE KEY ekgrp = ls_import-pur_group.
        IF sy-subrc <> 0.
          MESSAGE e014(zmmc15400) WITH TEXT-033 INTO lv_msg.
          APPEND lv_msg TO lt_errors.
        ENDIF.
      ENDIF.

      IF ls_import-currency IS INITIAL.
        MESSAGE e013(zmmc15400) WITH TEXT-021 INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ELSE.
        IF ls_import-currency <> 'VND'.
          MESSAGE e027(zmmc15400) INTO lv_msg.
          APPEND lv_msg TO lt_errors.
        ELSE.
          READ TABLE lth_tcurc TRANSPORTING NO FIELDS WITH TABLE KEY waers = ls_import-currency.
          IF sy-subrc <> 0.
            MESSAGE e028(zmmc15400) INTO lv_msg.
            APPEND lv_msg TO lt_errors.
          ENDIF.
        ENDIF.
      ENDIF.

      IF ls_import-po_item IS NOT INITIAL AND ls_import-po_item CN '0123456789'.
        MESSAGE e014(zmmc15400) WITH TEXT-022 INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ENDIF.

      IF ls_import-quantity IS NOT INITIAL AND ls_import-quantity CN '0123456789.,'.
        MESSAGE e014(zmmc15400) WITH TEXT-025 INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ENDIF.

      IF ls_import-net_price IS INITIAL.
        MESSAGE e013(zmmc15400) WITH TEXT-027 INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ELSEIF ls_import-net_price CN '0123456789.,'.
        MESSAGE e014(zmmc15400) WITH TEXT-027 INTO lv_msg.
        APPEND lv_msg TO lt_errors.
      ELSE.
        IF ls_import-net_price <= 0.
          MESSAGE e029(zmmc15400) INTO lv_msg.
          APPEND lv_msg TO lt_errors.
        ENDIF.
      ENDIF.

      IF ls_import-delivery_date IS NOT INITIAL.
        CALL FUNCTION 'CONVERT_DATE_TO_INTERNAL'
          EXPORTING
            date_external       = ls_import-delivery_date
            accept_initial_date = `.`
          IMPORTING
            date_internal       = lv_delivery_date
          EXCEPTIONS
            OTHERS              = 2.
        IF sy-subrc <> 0.
          MESSAGE e014(zmmc15400) WITH TEXT-028 INTO lv_msg.
          APPEND lv_msg TO lt_errors.
        ELSE.
          IF lv_delivery_date LT sy-datum.
            MESSAGE e030(zmmc15400) INTO lv_msg.
            APPEND lv_msg TO lt_errors.
          ENDIF.
        ENDIF.
      ENDIF.

      " PLANT VALIDATION FIX: biến lv_werks để check quyền ---
      DATA: lv_werks TYPE char4.
      DATA: lv_plant_valid TYPE abap_bool VALUE abap_false.
      lv_werks = ls_import-plant.

      IF ls_import-plant IS NOT INITIAL.
        READ TABLE lth_t001w TRANSPORTING NO FIELDS WITH TABLE KEY werks = ls_import-plant.
        IF sy-subrc <> 0.
          MESSAGE e014(zmmc15400) WITH TEXT-029 INTO lv_msg.
          APPEND lv_msg TO lt_errors.
        ELSE.
          AUTHORITY-CHECK OBJECT 'M_BEST_WRK' ID 'ACTVT' FIELD '01' ID 'WERKS' FIELD lv_werks.
          IF sy-subrc <> 0.
            APPEND 'NO AUTHORITY FOR THIS PLANT.' TO lt_errors.
          ELSE.
            lv_plant_valid = abap_true.
          ENDIF.
        ENDIF.
      ENDIF.
      CLEAR lv_werks.

      " =================== 2. MATERIAL VALIDATION ===================
      IF ls_import-material IS NOT INITIAL.
        DATA: lv_matnr_chk TYPE matnr.
        DATA: lv_mat_valid TYPE abap_bool VALUE abap_false.

        CALL FUNCTION 'CONVERSION_EXIT_MATN5_INPUT' EXPORTING input = ls_import-material IMPORTING output = lv_matnr_chk EXCEPTIONS OTHERS = 2.
        IF sy-subrc <> 0.
          MESSAGE e031(zmmc15400) INTO lv_msg.
          APPEND lv_msg TO lt_errors.
        ELSE.
          READ TABLE lth_mara INTO DATA(ls_mara) WITH TABLE KEY matnr = lv_matnr_chk.
          IF sy-subrc <> 0.
            MESSAGE e032(zmmc15400) INTO lv_msg.
            APPEND lv_msg TO lt_errors.
          ELSE.
            lv_mat_valid = abap_true.

            " CHỈNH SỬA
            IF ls_mara-bstme IS NOT INITIAL.
              ls_import-unit = ls_mara-bstme.
            ELSE.
              ls_import-unit = ls_mara-meins.
            ENDIF.

            READ TABLE lth_makt INTO DATA(ls_makt) WITH TABLE KEY matnr = lv_matnr_chk.
            IF sy-subrc = 0.
              ls_import-short_text = ls_makt-maktx.
            ENDIF.

            IF lv_plant_valid = abap_true AND ls_import-plant IS NOT INITIAL.
              READ TABLE lth_marc TRANSPORTING NO FIELDS WITH TABLE KEY matnr = lv_matnr_chk werks = ls_import-plant.
              IF sy-subrc <> 0.
                MESSAGE s018(zmmc15400) WITH ls_import-material ls_import-plant INTO lv_msg.
                APPEND lv_msg TO lt_errors.
              ENDIF.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDIF.

      " =================== 3. STORAGE LOCATION VALIDATION ===================
      IF ls_import-stge_loc IS NOT INITIAL.
        IF lv_plant_valid = abap_true.
          READ TABLE lth_t001l TRANSPORTING NO FIELDS WITH TABLE KEY werks = ls_import-plant lgort = ls_import-stge_loc.
          IF sy-subrc <> 0.
            MESSAGE e014(zmmc15400) WITH TEXT-030 INTO lv_msg.
            APPEND lv_msg TO lt_errors.
          ENDIF.
        ENDIF.
      ENDIF.

    ENDIF. " IF rb_new = abap_true.

    IF lt_errors IS NOT INITIAL.
      ls_import-status_icon = '@0A@'. " Red traffic light
      MESSAGE s033(zmmc15400) INTO ls_import-messages.
      LOOP AT lt_errors INTO DATA(lv_error).
        ls_log-po_id   = ls_import-po_id.
        ls_log-po_item = ls_import-po_item.

        ls_log-message = lv_error.
        APPEND ls_log TO gt_log.
      ENDLOOP.
    ELSE.
      ls_import-status_icon = '@08@'. " Green traffic light
      MESSAGE s034(zmmc15400) INTO ls_import-messages.
    ENDIF.

    APPEND ls_import TO lt_import_errors.
  ENDLOOP.

  gt_import[] = lt_import_errors[].

ENDFORM.


CLASS lcl_falv IMPLEMENTATION.
  METHOD evf_toolbar.
    super->evf_toolbar(
      EXPORTING
        e_object      = e_object
        e_interactive = e_interactive
    ).
  ENDMETHOD.

  METHOD evf_user_command.
    CASE e_ucomm.
      WHEN 'CHECK_DATA' OR 'FC01' OR zcl_falv_dynamic_status=>b_01.
        me->check_changed_data( ).
        PERFORM validate_import_data.
        PERFORM change_status.
        me->soft_refresh( ).
        PERFORM refresh_top_of_page.
      WHEN zcl_falv_dynamic_status=>b_02.
        IF me->is_ready_for_input( ) = 1.
          me->set_ready_for_input( 0 ).
        ELSE.
          me->set_ready_for_input( 1 ).
        ENDIF.
        me->soft_refresh( ).

        "ME23n
      WHEN zcl_falv_dynamic_status=>b_03.
        DATA: lt_rows TYPE lvc_t_row,
              ls_row  TYPE lvc_s_row.
        " lay id cua dong dang dc chon tren man hinh
        me->get_selected_rows( IMPORTING et_index_rows = lt_rows ).

        READ TABLE lt_rows INTO ls_row INDEX 1.
        IF sy-subrc = 0.
          READ TABLE gt_import INTO DATA(ls_alv) INDEX ls_row-index.
          IF sy-subrc = 0 AND ls_alv-po_number IS NOT INITIAL.
            SET PARAMETER ID 'BES' FIELD ls_alv-po_number.
            CALL TRANSACTION 'ME23N' AND SKIP FIRST SCREEN.
          ELSE.
            MESSAGE s000(zmmc15400) DISPLAY LIKE 'E'.
          ENDIF.
        ELSE.
          MESSAGE s001(zmmc15400) DISPLAY LIKE 'E'.
        ENDIF.

      WHEN '&DATA_SAVE'.
        super->evf_user_command( e_ucomm ).
        " Update in case user clicked save directly after editing
        me->check_changed_data( ).
        PERFORM post_data.
      WHEN OTHERS.
        super->evf_user_command( e_ucomm ).
    ENDCASE.
  ENDMETHOD.

  METHOD evf_top_of_page.
    go_dyndoc = e_dyndoc_id.
    e_dyndoc_id->add_text( text = TEXT-002 sap_style = cl_dd_area=>heading ).

    DATA: lv_html        TYPE string,
          lv_error_count TYPE int4.
    LOOP AT gt_import TRANSPORTING NO FIELDS WHERE status_icon = '@0A@'.
      lv_error_count += 1.
    ENDLOOP.
    lv_html = |</br><span style="font-weight: bold;">{ TEXT-003 }</span> { sy-datum DATE = ENVIRONMENT }</br>| &&
        |<span style="font-weight: bold;">{ TEXT-004 }</span> { sy-uzeit TIME = ENVIRONMENT }</br>| &&
        |<span style="font-weight: bold;">{ TEXT-005 }</span> { sy-uname }</br>| &&
        |<span style="font-weight: bold;">{ TEXT-006 }</span> { lv_error_count } </br>|.
    CLEAR: lv_error_count.
    e_dyndoc_id->add_static_html(
      string_with_html           = lv_html
    ).
  ENDMETHOD.


  METHOD evf_hotspot_click.
    CASE e_column_id-fieldname.
      WHEN 'MESSAGES'.
        READ TABLE gt_import INTO DATA(ls_data) INDEX e_row_id-index.
        IF sy-subrc = 0 AND ls_data-messages IS NOT INITIAL.
          DATA: lt_messages TYPE esp1_message_tab_type,
                ls_message  TYPE esp1_message_wa_type.
          LOOP AT gt_log INTO DATA(ls_log) WHERE po_id = ls_data-po_id AND po_item = ls_data-po_item.
            CLEAR ls_message.
            ls_message-msgty  = 'E'.
            ls_message-msgid  = '00'.
            ls_message-msgno  = '001'.
            ls_message-msgv1  = ls_log-message.
            ls_message-lineno = ls_data-po_item.
            APPEND ls_message TO lt_messages.
          ENDLOOP.
          IF lt_messages IS NOT INITIAL.
            CALL FUNCTION 'C14Z_MESSAGES_SHOW_AS_POPUP'
              TABLES
                i_message_tab = lt_messages.
          ENDIF.
        ENDIF.
      WHEN 'PO_NUMBER'.
        READ TABLE gt_import INTO ls_data INDEX e_row_id-index.
        IF sy-subrc = 0.
          DATA(lw_po) = ls_data-po_number.

          " === BỘ LỌC CHỐNG CLICK KÉP (DEBOUNCE) DÙNG ABAP MEMORY ===
          DATA: lv_last_po   TYPE char10,
                lv_last_time TYPE sy-uzeit.

          " Gọi trí nhớ tạm xem 2s vừa rồi có ai vừa bấm vào PO này không
          IMPORT po = lv_last_po time = lv_last_time FROM MEMORY ID 'Z_PO_CLICK'.
          IF sy-subrc = 0 AND lv_last_po = lw_po AND ( sy-uzeit - lv_last_time ) < 2.
            RETURN.
          ENDIF.

          " Lưu thông tin cú click hiện tại vào thẻ nhớ, tồn tại tối đa trong session
          lv_last_po   = lw_po.
          lv_last_time = sy-uzeit.
          EXPORT po = lv_last_po time = lv_last_time TO MEMORY ID 'Z_PO_CLICK'.
          " ==========================================================

          DATA: lv_url TYPE char512.

          lv_url = |https://s40lp1.ucc.cit.tum.de/sap/bc/ui2/flp?sap-client=324&sap-language=EN#ZSO_PO_F15100-display&/PurchaseOrder('{ lw_po }')| ##NO_TEXT.

          CALL FUNCTION 'CALL_BROWSER'
            EXPORTING
              url                    = lv_url
              new_window             = ''
            EXCEPTIONS
              frontend_not_supported = 1
              frontend_error         = 2
              prog_not_found         = 3
              no_batch               = 4
              unspecified_error      = 5
              OTHERS                 = 6.

          IF sy-subrc <> 0.
            MESSAGE s002(zmmc15400) DISPLAY LIKE 'E'.
          ENDIF.
        ENDIF.

    ENDCASE.
  ENDMETHOD.
ENDCLASS.

DATA falv TYPE REF TO lcl_falv.

FORM display_alv .
  PERFORM validate_import_data.
  SORT gt_import BY po_id po_item.
  falv ?= lcl_falv=>create( CHANGING ct_table = gt_import ) .
  CLEAR: falv->gui_status->excluded_buttons.

  " Add Check Data button to ALV toolbar
  falv->gui_status->fully_dynamic = abap_true.
  falv->gui_status->add_button(
    EXPORTING
      iv_button    = zcl_falv_dynamic_status=>b_01
      iv_icon      = icon_check
      iv_text      = TEXT-009
  ).

  falv->gui_status->add_button(
    EXPORTING
      iv_button    = zcl_falv_dynamic_status=>b_02
      iv_icon      = icon_change
      iv_text      = TEXT-010
  ).

  falv->title_v1 = TEXT-011.
  falv->layout->set_ctab_fname( 'CELL_COLOR' ).
  falv->column( 'STATUS_ICON' )->set_col_pos( 0 ).
  falv->column( 'STATUS_ICON' )->set_coltext( TEXT-013 ).
  falv->column( 'STATUS_ICON' )->set_icon( abap_true ).
  falv->column( 'MESSAGES' )->set_col_pos( 1 ).
  falv->column( 'MESSAGES' )->set_coltext( TEXT-014 ).
  falv->column( 'MESSAGES' )->set_hotspot( abap_true ).
  falv->column( 'MESSAGES' )->set_outputlen( 15 ).
  "an log ban cu
  falv->column( 'LOG' )->set_no_out( abap_true ).

  falv->column( 'EXCEL_ROW' )->set_coltext( TEXT-015 ).
  falv->column( 'EXCEL_ROW' )->set_col_pos( 2 ).
  falv->column( 'EXCEL_ROW' )->set_outputlen( 30 ).
  falv->column( 'PO_ID' )->set_coltext( TEXT-016 ).
  falv->column( 'PO_NUMBER' )->set_coltext( TEXT-017 ).
  falv->column( 'DOC_TYPE' )->set_coltext( TEXT-018 ).
  falv->column( 'VENDOR' )->set_coltext( TEXT-019 ).
  falv->column( 'PUR_GROUP' )->set_coltext( TEXT-020 ).
  falv->column( 'CURRENCY' )->set_coltext( TEXT-021 ).
  falv->column( 'PO_ITEM' )->set_coltext( TEXT-022 ).
  falv->column( 'ITEM_CAT' )->set_coltext( TEXT-023 ).
  falv->column( 'MATERIAL' )->set_coltext( TEXT-024  ).
  falv->column( 'QUANTITY' )->set_coltext( TEXT-025 ).
  falv->column( 'UNIT' )->set_coltext( TEXT-026 ).
  falv->column( 'UNIT' )->set_outputlen( 5 ).
  falv->column( 'NET_PRICE' )->set_coltext( TEXT-027 ).
  falv->column( 'DELIVERY_DATE' )->set_coltext( TEXT-028 ).
  falv->column( 'PLANT' )->set_coltext( TEXT-029 ).
  falv->column( 'PLANT' )->set_outputlen( 5 ).
  falv->column( 'STGE_LOC' )->set_coltext( TEXT-030 ).

  " Set editable fields
  falv->column( 'DOC_TYPE' )->set_edit( abap_true ).
  falv->column( 'VENDOR' )->set_edit( abap_true ).
  falv->column( 'PUR_GROUP' )->set_edit( abap_true ).
  falv->column( 'CURRENCY' )->set_edit( abap_true ).
  falv->column( 'PO_ITEM' )->set_edit( abap_true ).
  falv->column( 'ITEM_CAT' )->set_edit( abap_true ).
  falv->column( 'MATERIAL' )->set_edit( abap_true ).
  falv->column( 'SHORT_TEXT' )->set_coltext( TEXT-035 ).
  falv->column( 'QUANTITY' )->set_edit( abap_true ).
  falv->column( 'NET_PRICE' )->set_edit( abap_true ).
  falv->column( 'DELIVERY_DATE' )->set_edit( abap_true ).
  falv->column( 'PLANT' )->set_edit( abap_true ).
  falv->column( 'STGE_LOC' )->set_edit( abap_true ).
  falv->column( 'STGE_LOC' )->set_outputlen( 15 ).

  DATA: lw_row TYPE int4.
  lw_row = 1 .
  LOOP AT gt_import[] INTO DATA(ls_alv).
    IF ls_alv-status_icon EQ '@08@'.
      falv->set_cell_color(
      EXPORTING
        iv_fieldname = 'STATUS_ICON'
        iv_color     = VALUE #( col = 4 int = 1 inv = 1  )
        iv_row       = lw_row
      ).
    ELSE.
      falv->set_cell_color(
      EXPORTING
        iv_fieldname = 'STATUS_ICON'
        iv_color     = VALUE #( col = 6 int = 1 inv = 1  )
        iv_row       = lw_row
      ).
    ENDIF.
    lw_row = lw_row + 1.
  ENDLOOP.
  falv->column( 'PO_NUMBER' )->set_no_out( 'X' ).
*  falv->layout->set_cwidth_opt( abap_true ).
  falv->layout->set_zebra( abap_true ).
  " Enable ready-for-input mode to ensure edited data is sent to backend
  falv->set_ready_for_input( 0 ).
  falv->top_of_page_height = 160.

  falv->show_top_of_page( )->display( ).
ENDFORM.

FORM post_data .
  DATA: ls_poheader    TYPE bapimepoheader,
        ls_poheaderx   TYPE bapimepoheaderx,
        lt_poitem      TYPE TABLE OF bapimepoitem,
        ls_poitem      TYPE bapimepoitem,
        lt_poitemx     TYPE TABLE OF bapimepoitemx,
        ls_poitemx     TYPE bapimepoitemx,
        lt_poschedule  TYPE TABLE OF bapimeposchedule,
        lt_poschedulex TYPE TABLE OF bapimeposchedulx,
        lt_return      TYPE TABLE OF bapiret2,
        lv_ponumber    TYPE bapimepoheader-po_number,
        lv_vendor      TYPE lifnr,
        lv_material    TYPE matnr18,
        lv_preq_no     TYPE banfn,
        lt_return_all  TYPE TABLE OF bapiret2,
        lv_error       TYPE abap_bool,
        lv_unit        TYPE bstme.

  SORT gt_import BY po_id po_item.
  LOOP AT gt_import TRANSPORTING NO FIELDS WHERE status_icon = '@0A@'.
    lv_error = abap_true.
  ENDLOOP.
  IF lv_error = abap_true.
    MESSAGE e009(zmmc15400).
    EXIT.
  ENDIF.
  CLEAR: lv_error.

  LOOP AT gt_import INTO DATA(ls_import) GROUP BY ls_import-po_id INTO DATA(lt_group).
    CLEAR: ls_poheader, ls_poheaderx, lt_poitem, lt_poitemx,
           lt_poschedule, lt_poschedulex, lt_return, lv_ponumber.

    READ TABLE gt_import INTO ls_import WITH KEY po_id = lt_group.
    IF sy-subrc = 0.
      "nap du lieu vao header BAPI
      ls_poheader-doc_type    = ls_import-doc_type.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
        EXPORTING
          input  = ls_import-vendor
        IMPORTING
          output = lv_vendor.
      ls_poheader-vendor      = lv_vendor.
      ls_poheader-comp_code   = gv_comp_code.
      ls_poheader-purch_org   = gv_purch_org.
      ls_poheader-pur_group   = ls_import-pur_group.
      ls_poheader-currency    = ls_import-currency.
      CLEAR: lv_vendor.
      ls_poheaderx-doc_type   = 'X'.
      ls_poheaderx-vendor     = 'X'.
      ls_poheaderx-comp_code  = 'X'.
      ls_poheaderx-purch_org  = 'X'.
      ls_poheaderx-pur_group  = 'X'.
      ls_poheaderx-currency   = 'X'.
    ENDIF.

    LOOP AT GROUP lt_group INTO ls_import.
      ls_poitem-po_item = ls_import-po_item.
      IF ls_import-quantity IS NOT INITIAL.
        ls_poitem-quantity = ls_import-quantity.
      ENDIF.

      CALL FUNCTION 'CONVERSION_EXIT_MATN5_INPUT'
        EXPORTING
          input  = ls_import-material
        IMPORTING
          output = lv_material
        EXCEPTIONS
          OTHERS = 2.
      IF sy-subrc = 0.
        ls_poitem-material = lv_material.
      ENDIF.
      IF ls_import-short_text IS INITIAL.
        SELECT SINGLE maktx FROM makt JOIN mara ON makt~matnr = mara~matnr
          INTO @ls_poitem-short_text
          WHERE makt~matnr = @lv_material.
      ELSE.
        ls_poitem-short_text = ls_import-short_text.
      ENDIF.

      ls_poitem-plant = ls_import-plant.
      ls_poitem-stge_loc = ls_import-stge_loc.

      IF ls_import-item_cat IS NOT INITIAL.
        SELECT SINGLE pstyp FROM t163y INTO @ls_poitem-item_cat
          WHERE spras = @sy-langu
            AND epstp = @ls_import-item_cat.
        IF sy-subrc <> 0.
          ls_poitem-item_cat = ls_import-item_cat.
        ENDIF.
      ELSE.
        ls_poitem-item_cat = '0'.
      ENDIF.

      ls_poitem-preq_item = ls_import-po_item.
      ls_poitem-net_price = ls_import-net_price.
      ls_poitem-po_unit   = ls_import-unit.

      APPEND ls_poitem TO lt_poitem.
      CLEAR: ls_poitem, lv_material, lv_preq_no.

      ls_poitemx-po_item = ls_import-po_item.
      ls_poitemx-po_itemx = 'X'.
      IF ls_import-quantity IS NOT INITIAL.
        ls_poitemx-quantity = 'X'.
      ENDIF.
      IF ls_import-net_price IS NOT INITIAL.
        ls_poitemx-net_price = 'X'.
      ENDIF.

      ls_poitemx-stge_loc = 'X'.
      ls_poitemx-po_unit  = 'X'.

      IF rb_new = abap_true.
        ls_poitemx-plant = 'X'.
        ls_poitemx-material = 'X'.
        ls_poitemx-short_text = 'X'.
        ls_poitemx-item_cat = 'X'.
        APPEND VALUE #( po_item       = ls_import-po_item
                        sched_line    = '0001'
                        delivery_date = ls_import-delivery_date
                        quantity      = ls_import-quantity
                      ) TO lt_poschedule.
        APPEND VALUE #( po_item       = ls_import-po_item
                      po_itemx      = 'X'
                      sched_line    = '0001'
                      sched_linex   = 'X'
                      delivery_date = 'X'
                      quantity      = 'X'
                    ) TO lt_poschedulex.

      ENDIF.
      APPEND ls_poitemx TO lt_poitemx.
      CLEAR: ls_poitemx.

    ENDLOOP.

    CALL FUNCTION 'BAPI_PO_CREATE1'
      EXPORTING
        poheader         = ls_poheader
        poheaderx        = ls_poheaderx
        testrun          = p_test
        no_price_from_po = 'X'
      IMPORTING
        exppurchaseorder = lv_ponumber
      TABLES
        return           = lt_return
        poitem           = lt_poitem
        poitemx          = lt_poitemx
        poschedule       = lt_poschedule
        poschedulex      = lt_poschedulex.

    DATA: lv_has_error TYPE abap_bool.
    CLEAR lv_has_error.
    LOOP AT lt_return TRANSPORTING NO FIELDS WHERE type = 'E' OR type = 'A'.
      lv_has_error = abap_true.
      EXIT.
    ENDLOOP.

    IF lv_has_error = abap_false AND lv_ponumber IS NOT INITIAL.
      LOOP AT gt_import ASSIGNING FIELD-SYMBOL(<fs_import>) WHERE po_id = lt_group.
        <fs_import>-po_number   = lv_ponumber.
        MESSAGE s010(zmmc15400) INTO <fs_import>-messages.
        <fs_import>-status_icon = '@5B@'.
      ENDLOOP.
    ELSE.
      LOOP AT gt_import ASSIGNING <fs_import> WHERE po_id = lt_group.
        MESSAGE e011(zmmc15400) INTO <fs_import>-messages.
        <fs_import>-status_icon = '@0A@'.
      ENDLOOP.
      LOOP AT lt_return INTO DATA(ls_ret) WHERE type = 'E' OR type = 'A'.
        DATA: ls_log TYPE gty_log.
        ls_log-po_id = lt_group.
        ls_log-message = ls_ret-message.
        APPEND ls_log TO gt_log.
      ENDLOOP.
    ENDIF.

    READ TABLE lt_return TRANSPORTING NO FIELDS WITH KEY type = 'E'.
    IF sy-subrc = 0.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    ELSEIF lv_ponumber IS NOT INITIAL.
      IF p_test  = abap_false.
        CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
          EXPORTING
            wait = 'X'.
      ENDIF.
    ENDIF.
    APPEND LINES OF lt_return TO lt_return_all.
  ENDLOOP.

  CALL FUNCTION 'C14ALD_BAPIRET2_SHOW'
    TABLES
      i_bapiret2_tab = lt_return_all.

  IF p_test IS INITIAL.
    DATA: lv_any_success TYPE abap_bool.
    CLEAR lv_any_success.
    LOOP AT gt_import TRANSPORTING NO FIELDS WHERE status_icon = '@5B@'.
      lv_any_success = abap_true.
      EXIT.
    ENDLOOP.

    falv->column( 'PO_NUMBER' )->set_no_out( abap_false ).
    falv->column( 'PO_NUMBER' )->set_hotspot( abap_true ).
    falv->set_ready_for_input( 0 ).

    IF lv_any_success = abap_true.
      falv->gui_status->add_button(
        EXPORTING
          iv_button = zcl_falv_dynamic_status=>b_03
          iv_icon   = icon_display
          iv_text   = TEXT-012
      ).

      falv->gui_status->hide_button( zcl_falv_dynamic_status=>b_02 ).
      falv->gui_status->hide_button( zcl_falv_dynamic_status=>b_01 ).
      APPEND '&DATA_SAVE' TO falv->gui_status->excluded_buttons.
    ENDIF.

    cl_gui_cfw=>set_new_ok_code( 'DUMMY' ).
    falv->soft_refresh( ).
    PERFORM refresh_top_of_page.
  ENDIF.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form change_status
*&---------------------------------------------------------------------*
FORM change_status .
  DATA: lw_row TYPE int4.
  CLEAR: lw_row.
  lw_row = 1 .
  LOOP AT gt_import[] INTO DATA(ls_alv).
    IF ls_alv-status_icon EQ '@08@'.
      falv->set_cell_color(
      EXPORTING
        iv_fieldname = 'STATUS_ICON'
        iv_color     = VALUE #( col = 4 int = 1 inv = 1  )
        iv_row       = lw_row
      ).
    ELSE.
      falv->set_cell_color(
      EXPORTING
        iv_fieldname = 'STATUS_ICON'
        iv_color     = VALUE #( col = 6 int = 1 inv = 1  )
        iv_row       = lw_row
      ).
    ENDIF.
    lw_row = lw_row + 1.
  ENDLOOP.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form refresh_top_of_page
*&---------------------------------------------------------------------*
FORM refresh_top_of_page.
  IF go_dyndoc IS NOT INITIAL AND falv->top_of_page_container IS NOT INITIAL.
    DATA: lv_html        TYPE string,
          lv_error_count TYPE int4.
    LOOP AT gt_import TRANSPORTING NO FIELDS WHERE status_icon = '@0A@'.
      lv_error_count += 1.
    ENDLOOP.
    go_dyndoc->initialize_document( ).
    go_dyndoc->add_text( text = TEXT-002 sap_style = cl_dd_area=>heading ).
    lv_html = |</br><span style="font-weight: bold;">{ TEXT-003 }</span> { sy-datum DATE = ENVIRONMENT }</br>| &&
        |<span style="font-weight: bold;">{ TEXT-004 }:</span> { sy-uzeit TIME = ENVIRONMENT }</br>| &&
        |<span style="font-weight: bold;">{ TEXT-005 }</span> { sy-uname }</br>| &&
        |<span style="font-weight: bold;">{ TEXT-006 }</span> { lv_error_count } </br>|.
    go_dyndoc->add_static_html( string_with_html = lv_html ).
    go_dyndoc->display_document( reuse_control = 'X' parent = falv->top_of_page_container ).
  ENDIF.
ENDFORM.
