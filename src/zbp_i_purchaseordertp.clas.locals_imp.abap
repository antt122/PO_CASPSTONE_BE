CLASS lhc_header DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR header RESULT result.

    METHODS create FOR MODIFY
      IMPORTING entities FOR CREATE header.

    METHODS update FOR MODIFY
      IMPORTING entities FOR UPDATE header.

    METHODS delete FOR MODIFY
      IMPORTING keys FOR DELETE header.

    METHODS read FOR READ
      IMPORTING keys FOR READ header RESULT result.

    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK header.

    METHODS rba_poitem FOR READ
      IMPORTING keys_rba FOR READ header\_poitem FULL result_requested RESULT result LINK association_links.

    METHODS cba_poitem FOR MODIFY
      IMPORTING entities_cba FOR CREATE header\_poitem.
    METHODS rba_pochangelog FOR READ
      IMPORTING keys_rba FOR READ header\_pochangelog FULL result_requested RESULT result LINK association_links.

    METHODS cba_pochangelog FOR MODIFY
      IMPORTING entities_cba FOR CREATE header\_pochangelog.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR header RESULT result.
    METHODS requestdelete FOR MODIFY
      IMPORTING keys FOR ACTION header~requestdelete.

    METHODS cba_attachment FOR MODIFY
      IMPORTING entities_cba FOR CREATE header\_attachment.

    METHODS cba_text FOR MODIFY
      IMPORTING entities_cba FOR CREATE header\_potext.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR header RESULT result.
    METHODS validateitems FOR VALIDATE ON SAVE
      IMPORTING keys FOR header~validateitems.
    METHODS validateheaderdata FOR VALIDATE ON SAVE
      IMPORTING keys FOR header~validateheaderdata.


ENDCLASS.
* This section configures the Transactional Buffer, a central static class
* used to manage in-memory data states for Purchase Orders in an unmanaged RAP scenario.
CLASS zcl_t_buffer DEFINITION.
  PUBLIC SECTION.

*     This section configures the Internal Data Structures, a set of custom type
*     definitions used to mirror the entity models for processing within the local memory buffer.
    TYPES: tt_header TYPE TABLE OF ZI_PurchaseOrderTP        WITH DEFAULT KEY,
           tt_item   TYPE TABLE OF ZI_PurchaseOrderItemTP    WITH DEFAULT KEY,
           tt_log    TYPE TABLE OF zpochange                 WITH DEFAULT KEY,
           tt_text   TYPE TABLE OF ZI_PurchaseOrderTextTP    WITH DEFAULT KEY,
           tt_attach TYPE TABLE OF ZI_PurchaseOrderAttachTP  WITH DEFAULT KEY.

*     This section configures ID Mapping and Key Structures, a technical schema
*     used to synchronize temporary identifiers with permanent SAP document numbers and UUIDs.
    TYPES: BEGIN OF tt_item_key,
             PoNumber TYPE ZI_PurchaseOrderItemTP-PoNumber,
             PoItem   TYPE ZI_PurchaseOrderItemTP-PoItem,
           END OF tt_item_key.

    TYPES: BEGIN OF ty_mapping,
             pid     TYPE  ZI_PurchaseOrderTP-PoNumber,
             real_no TYPE ZI_PurchaseOrderTP-PoNumber,
           END OF ty_mapping.

    TYPES: BEGIN OF ty_key,
             real_no TYPE ZI_PurchaseOrderTP-PoNumber,
           END OF ty_key.

    TYPES: BEGIN OF ty_text_key,
             PoNumber TYPE ebeln,
             TextUuid TYPE sysuuid_x16,
           END OF ty_text_key.

    TYPES: BEGIN OF ty_attach_key,
             PoNumber   TYPE ebeln,
             AttachUuid TYPE sysuuid_x16,
             Filename   TYPE string,
           END OF ty_attach_key.

    TYPES: tt_mapping     TYPE TABLE OF ty_mapping    WITH DEFAULT KEY,
           tt_delete_keys TYPE TABLE OF ty_key        WITH DEFAULT KEY.


*     This section configures the Static Global Buffer, a collection of internal tables
*     used to store pending creates, updates, and deletions across all entities during a single LUW(Logical Unit of Work) .
    CLASS-DATA: mt_header_create TYPE tt_header,
                mt_item_create   TYPE tt_item,
                mt_po_delete     TYPE tt_delete_keys,
                mt_header_change TYPE tt_header,
                mt_item_change   TYPE tt_item,
                mt_log_create    TYPE tt_log,
                mt_item_delete   TYPE TABLE OF tt_item_key,
                mt_text_create   TYPE tt_text,
                mt_text_change   TYPE tt_text,
                mt_text_delete   TYPE TABLE OF ty_text_key,

                mt_attach_create TYPE tt_attach,
                mt_attach_change TYPE tt_attach,
                mt_attach_delete TYPE TABLE OF ty_attach_key.

*     This section configures the Buffer Management API, a suite of methods
*     used to maintain and manipulate data within the memory staging area.
    CLASS-METHODS:
      create_po_buffer            IMPORTING is_header TYPE ZI_PurchaseOrderTP
                                            is_items  TYPE tt_item,
      add_item_to_buffer          IMPORTING   is_item     TYPE ZI_PurchaseOrderItemTP,
      add_delete_to_buffer        IMPORTING iv_po_number TYPE ZI_PurchaseOrderTP-PoNumber
                                            iv_reason    TYPE string OPTIONAL,
      add_header_change_buffer    IMPORTING   is_header   TYPE ZI_PurchaseOrderTP,
      add_item_change_buffer      IMPORTING   is_item     TYPE ZI_PurchaseOrderItemTP,
      add_item_delete_buffer      IMPORTING iv_po_number TYPE ebeln
                                            iv_po_item   TYPE ebelp
                                            iv_reason    TYPE string OPTIONAL,
      cleanup.

*     This section configures the Integration and Persistence Layer, a set of methods
*     used to trigger BAPI calls for permanent database updates and manage the generation of change logs.
    CLASS-METHODS:
      create_po_via_bapi          EXPORTING et_mapping TYPE tt_mapping
                                            et_msg     TYPE bapiret2_t,

      compare_and_log          IMPORTING iv_po_number TYPE ebeln
                                         iv_po_item   TYPE ebelp OPTIONAL
                                         is_old_data  TYPE any
                                         is_new_data  TYPE any,
      update_po_via_bapi       EXPORTING et_msg TYPE bapiret2_t,

      save_log_db.

*     This section configures the Unstructured Data Services, a specialized interface
*     used to handle binary attachments and long texts via standard SAP GOS and DB mechanisms.
    CLASS-METHODS:
      add_text_to_buffer       IMPORTING is_text TYPE ZI_PurchaseOrderTextTP,
      add_text_change_buffer   IMPORTING is_text TYPE ZI_PurchaseOrderTextTP,
      add_text_delete_buffer   IMPORTING iv_ponumber TYPE ebeln iv_uuid TYPE sysuuid_x16,

      add_attach_to_buffer     IMPORTING is_attach TYPE ZI_PurchaseOrderAttachTP,
      add_attach_change_buffer IMPORTING is_attach TYPE ZI_PurchaseOrderAttachTP,
      add_attach_delete_buffer IMPORTING iv_ponumber TYPE ebeln iv_uuid TYPE sysuuid_x16 iv_filename TYPE string,

      process_attachments_and_texts,
      attach_to_gos            IMPORTING iv_po_number TYPE bapimepoheader-po_number iv_filename TYPE string iv_mimetype TYPE string iv_content TYPE xstring,
      delete_from_gos          IMPORTING iv_po_number TYPE bapimepoheader-po_number iv_filename TYPE string.

ENDCLASS.

CLASS lhc_header IMPLEMENTATION.

  METHOD get_global_authorizations.
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      AUTHORITY-CHECK OBJECT 'M_BEST_EKO'
        ID 'EKORG' DUMMY
        ID 'ACTVT' FIELD '01'.

      result-%create = COND #( WHEN sy-subrc = 0
                               THEN if_abap_behv=>auth-allowed
                               ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.

  METHOD create.
    DATA: lv_po_temp TYPE ebeln.
    LOOP AT entities ASSIGNING FIELD-SYMBOL(<fs_entity>).
      AUTHORITY-CHECK OBJECT 'M_BEST_EKO'
        ID 'EKORG' FIELD <fs_entity>-PurchOrg
        ID 'ACTVT' FIELD '01'.

      IF sy-subrc <> 0.
        APPEND VALUE #( %cid = <fs_entity>-%cid ) TO failed-header.
        APPEND VALUE #( %cid = <fs_entity>-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = 'You are not authorized to create POs for this purchasing organization.' ) ) TO reported-header.
        CONTINUE.
      ENDIF.
      DATA(ls_po_header) = CORRESPONDING ZI_PurchaseOrderTP( <fs_entity> ).
      CALL FUNCTION 'NUMBER_GET_NEXT'
        EXPORTING
          nr_range_nr = '01' "DATA TYPE
          object      = 'ZTEMP_PO'
        IMPORTING
          number      = lv_po_temp
        EXCEPTIONS
          OTHERS      = 1.
      ls_po_header-PoNumber = lv_po_temp.
      zcl_t_buffer=>create_po_buffer( is_header = ls_po_header is_items = VALUE #(  ) ) .
      APPEND VALUE #( %cid = <fs_entity>-%cid PoNumber = ls_po_header-PoNumber ) TO mapped-header.
    ENDLOOP.
  ENDMETHOD.

  METHOD update.
    DATA: ls_header_db  TYPE ZI_PurchaseOrderTP,
          ls_header_new TYPE ZI_PurchaseOrderTP.

    LOOP AT entities ASSIGNING FIELD-SYMBOL(<fs_entity>).

      SELECT SINGLE * FROM ZI_PurchaseOrderTP
        WHERE PoNumber = @<fs_entity>-PoNumber
        INTO @ls_header_db.

      IF sy-subrc = 0.
        AUTHORITY-CHECK OBJECT 'M_BEST_EKO'
          ID 'EKORG' FIELD ls_header_db-PurchOrg
          ID 'ACTVT' FIELD '02'.

        IF sy-subrc <> 0.
          APPEND VALUE #( %tky = <fs_entity>-%tky ) TO failed-header.
          APPEND VALUE #( %tky = <fs_entity>-%tky
                          %msg = new_message_with_text(
                                   severity = if_abap_behv_message=>severity-error
                                   text     = |You are not authorized to update POs for this purchasing organization. { ls_header_db-PurchOrg }| )
                        ) TO reported-header.
          CONTINUE.
        ENDIF.
      ENDIF.

      ls_header_new = ls_header_db.

      IF <fs_entity>-%control-PoDate = if_abap_behv=>mk-on.
        ls_header_new-PoDate = <fs_entity>-PoDate.
      ENDIF.

      IF <fs_entity>-%control-DeliveryDate = if_abap_behv=>mk-on.
        ls_header_new-DeliveryDate = <fs_entity>-DeliveryDate.
      ENDIF.


      zcl_t_buffer=>compare_and_log(
        iv_po_number = <fs_entity>-PoNumber
        is_old_data  = ls_header_db
        is_new_data  = ls_header_new
      ).

      zcl_t_buffer=>add_header_change_buffer( ls_header_new ).

    ENDLOOP.
  ENDMETHOD.

  METHOD delete.
  ENDMETHOD.

  METHOD read.
    IF keys IS INITIAL.
      RETURN.
    ENDIF.

    DATA lt_keys LIKE keys.
    lt_keys = keys.

    LOOP AT lt_keys ASSIGNING FIELD-SYMBOL(<k>).
      IF <k>-PoNumber IS NOT INITIAL.
        <k>-PoNumber = |{ <k>-PoNumber ALPHA = IN }|.
      ENDIF.
    ENDLOOP.

    SELECT *
      FROM ZI_PurchaseOrderTP
      FOR ALL ENTRIES IN @lt_keys
      WHERE PoNumber = @lt_keys-PoNumber
      INTO TABLE @DATA(lt_table).

    result = CORRESPONDING #( lt_table ).

    DATA lt_found TYPE HASHED TABLE OF ebeln WITH UNIQUE KEY table_line.
    lt_found = VALUE #( FOR r IN lt_table ( r-PoNumber ) ).

    LOOP AT lt_keys INTO DATA(ls_key).

      IF ls_key-PoNumber IS INITIAL OR
         NOT line_exists( lt_found[ table_line = ls_key-PoNumber ] ).

        INSERT VALUE #(
          %tky  = ls_key-%tky
          %fail = VALUE #( cause = if_abap_behv=>cause-not_found )
        ) INTO TABLE failed-Header.

        INSERT VALUE #(
          %tky = ls_key-%tky
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = COND string(
                                WHEN ls_key-PoNumber IS INITIAL
                                THEN |Read failed: PoNumber is initial (draft context)|
                                ELSE |PO { ls_key-PoNumber } not found|
                              )
                 )
        ) INTO TABLE reported-Header.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD lock.
  ENDMETHOD.

  METHOD rba_poitem.
  ENDMETHOD.

  METHOD cba_poitem.
    " 1. Đọc dữ liệu từ Header Draft để lấy trường DeliveryDate ảo
    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY Header
        FIELDS ( DeliveryDate )
        WITH CORRESPONDING #( entities_cba )
      RESULT DATA(lt_headers).

    LOOP AT entities_cba ASSIGNING FIELD-SYMBOL(<fs_header_with_item>).
      DATA(lv_po_num) = <fs_header_with_item>-PoNumber.

      " Lấy ngày từ Header nháp vừa đọc được
      READ TABLE lt_headers WITH KEY PoNumber = lv_po_num INTO DATA(ls_h_draft).
      DATA(lv_header_date) = ls_h_draft-DeliveryDate.

      " --- Phần tính toán PoItem
      SELECT MAX( PoItem ) FROM ZI_PurchaseOrderItemTP
        INTO @DATA(lv_max_db)
        WHERE PoNumber = @lv_po_num.

      DATA(lv_max_buff) = CONV ebelp( '00000' ).
      LOOP AT zcl_t_buffer=>mt_item_create INTO DATA(ls_buff) WHERE PoNumber = lv_po_num.
        IF ls_buff-PoItem > lv_max_buff. lv_max_buff = ls_buff-PoItem. ENDIF.
      ENDLOOP.
      DATA(lv_current_item) = COND ebelp( WHEN lv_max_db > lv_max_buff THEN lv_max_db ELSE lv_max_buff ).

      " 2. Duyệt qua các Item mới được thêm trên UI
      LOOP AT <fs_header_with_item>-%target ASSIGNING FIELD-SYMBOL(<fs_item_data>).
        DATA(ls_item) = CORRESPONDING ZI_PurchaseOrderItemTP( <fs_item_data> ).

        lv_current_item += 10.
        ls_item-PoNumber = lv_po_num.
        ls_item-PoItem   = |{ lv_current_item ALPHA = IN }|.
        ls_item-DeliveryDate = lv_header_date.

        zcl_t_buffer=>add_item_to_buffer( is_item = ls_item ).

        APPEND VALUE #(
            %cid = <fs_item_data>-%cid
            ponumber = lv_po_num
            poitem = ls_item-PoItem
        ) TO mapped-poitem.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD rba_Pochangelog.
  ENDMETHOD.

  METHOD cba_pochangelog.
    LOOP AT entities_cba ASSIGNING FIELD-SYMBOL(<fs_header>).
      LOOP AT <fs_header>-%target ASSIGNING FIELD-SYMBOL(<fs_log_data>).

        " BẢN VÁ LỖI: Chỉ đẩy vào buffer xóa ITEM nếu FieldName thực sự là PO_ITEM
        IF <fs_log_data>-FieldName = 'PO_ITEM' AND <fs_log_data>-NewValue = 'DELETED'.
          zcl_t_buffer=>add_item_delete_buffer(
                    iv_po_number = <fs_header>-PoNumber
                    iv_po_item   = <fs_log_data>-PoItem
                    iv_reason    = CONV string( <fs_log_data>-ChangeReason )
                  ).
        ENDIF.

        APPEND VALUE #(
          %cid      = <fs_log_data>-%cid
          LogID     = <fs_log_data>-LogID
        ) TO mapped-pochangelog.

      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.



  METHOD get_instance_features.
    " 1. Đọc dữ liệu của các PO đang được mở trên màn hình
    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY Header
      FIELDS ( PoNumber ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_po_headers).

    " 2. Duyệt qua từng PO và gán trạng thái Khóa/Mở
    result = VALUE #( FOR ls_po IN lt_po_headers

      LET lv_lock_state = COND #( WHEN ls_po-PoNumber IS NOT INITIAL
                                  THEN if_abap_behv=>fc-f-read_only
                                  ELSE if_abap_behv=>fc-f-unrestricted )

      " Gán trạng thái lv_lock_state đó cho toàn bộ 6 trường của bạn
      IN ( %tky                     = ls_po-%tky
           %field-CompanyCode       = lv_lock_state
           %field-PoType            = lv_lock_state
           %field-Supplier          = lv_lock_state
           %field-PurchOrg          = lv_lock_state
           %field-PurchGroup        = lv_lock_state
           %field-DocumentCurrency  = lv_lock_state
           ) ).

  ENDMETHOD.

  METHOD requestDelete.
    DATA: lv_reason   TYPE string,
          lt_items_db TYPE TABLE OF ZI_PurchaseOrderItemTP.

    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY Header
      FIELDS ( PurchOrg ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    LOOP AT keys INTO DATA(ls_key).
      ASSIGN lt_headers[  PoNumber  = ls_key-PoNumber
                          %is_draft = ls_key-%is_draft ] TO FIELD-SYMBOL(<ls_header>).
      IF sy-subrc <> 0. CONTINUE. ENDIF.

      AUTHORITY-CHECK OBJECT 'M_BEST_EKO'
        ID 'EKORG' FIELD <ls_header>-PurchOrg
        ID 'ACTVT' FIELD '06'.

      IF sy-subrc <> 0.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-header.
        APPEND VALUE #( %tky = ls_key-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = |You are not authorized to delete POs for this purchasing organization. { <ls_header>-PurchOrg }| )
                      ) TO reported-header.
        CONTINUE.
      ENDIF.

      lv_reason = ls_key-%param-Reason.

      IF ls_key-%is_draft = abap_true.
        MODIFY ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
            ENTITY Header
            EXECUTE Discard
            FROM VALUE #( ( %key = ls_key-%key ) )
            FAILED DATA(lt_failed)
            REPORTED DATA(lt_reported).

        APPEND LINES OF lt_failed-header   TO failed-header.
        APPEND LINES OF lt_reported-header TO reported-header.

      ELSE.
        SELECT PoNumber, PoItem
          FROM ZI_PurchaseOrderItemTP
          WHERE PoNumber = @ls_key-PoNumber
          INTO CORRESPONDING FIELDS OF TABLE @lt_items_db.

        LOOP AT lt_items_db INTO DATA(ls_item).
          zcl_t_buffer=>add_item_delete_buffer(
            iv_po_number = ls_item-PoNumber
            iv_po_item   = ls_item-PoItem
            iv_reason    = lv_reason
          ).
        ENDLOOP.

        zcl_t_buffer=>add_delete_to_buffer(
          iv_po_number = ls_key-PoNumber
          iv_reason    = lv_reason
        ).

        MODIFY ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
          ENTITY Header
          DELETE FROM VALUE #( ( %tky = ls_key-%tky ) ).
      ENDIF.

      APPEND VALUE #( %tky = ls_key-%tky %cid = ls_key-%cid_ref ) TO mapped-header.

    ENDLOOP.
  ENDMETHOD.

  METHOD cba_attachment.
    LOOP AT entities_cba ASSIGNING FIELD-SYMBOL(<fs_header>).
      LOOP AT <fs_header>-%target ASSIGNING FIELD-SYMBOL(<fs_att_data>).
        DATA(ls_att) = CORRESPONDING ZI_PurchaseOrderAttachTP( <fs_att_data> ).
        ls_att-PoNumber = <fs_header>-PoNumber.
        TRY. ls_att-AttachUuid = cl_system_uuid=>create_uuid_x16_static( ). CATCH cx_uuid_error. ENDTRY.

        DATA(lv_is_valid_format) = abap_false.
        DATA(lv_ext) = VALUE string( ).

        SPLIT ls_att-Filename AT '.' INTO TABLE DATA(lt_parts).
        DATA(lv_cnt) = lines( lt_parts ).

        IF lv_cnt > 1.
          READ TABLE lt_parts INDEX lv_cnt INTO lv_ext.
          CASE to_upper( lv_ext ).
            WHEN 'PDF'.
              ls_att-MimeType = 'application/pdf'.
              lv_is_valid_format = abap_true.
            WHEN 'JPG' OR 'JPEG'.
              ls_att-MimeType = 'image/jpeg'.
              lv_is_valid_format = abap_true.
            WHEN 'PNG'.
              ls_att-MimeType = 'image/png'.
              lv_is_valid_format = abap_true.
            WHEN 'TXT'.
              ls_att-MimeType = 'text/plain'.
              lv_is_valid_format = abap_true.
            WHEN 'XLS'.
              ls_att-MimeType = 'application/vnd.ms-excel'.
              lv_is_valid_format = abap_true.
            WHEN 'XLSX'.
              ls_att-MimeType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'.
              lv_is_valid_format = abap_true.
            WHEN 'DOC'.
              ls_att-MimeType = 'application/msword'.
              lv_is_valid_format = abap_true.
            WHEN 'DOCX'.
              ls_att-MimeType = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'.
              lv_is_valid_format = abap_true.
            WHEN OTHERS.
              lv_is_valid_format = abap_false.
          ENDCASE.
        ENDIF.

        IF lv_is_valid_format = abap_false.
          APPEND VALUE #( %cid = <fs_att_data>-%cid ) TO failed-attachment.
          APPEND VALUE #(
            %cid = <fs_att_data>-%cid
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = |Invalid '.{ lv_ext }'. Use PDF,JPG,PNG,DOC,XLS,TXT| )
          ) TO reported-attachment.

          CONTINUE.
        ENDIF.

        IF <fs_att_data>-MimeType IS NOT INITIAL.
          ls_att-MimeType = <fs_att_data>-MimeType.
        ENDIF.

        zcl_t_buffer=>add_attach_to_buffer( ls_att ).
        APPEND VALUE #( %cid = <fs_att_data>-%cid AttachUuid = ls_att-AttachUuid ) TO mapped-attachment.

      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD cba_text.
    LOOP AT entities_cba ASSIGNING FIELD-SYMBOL(<fs_header>).
      LOOP AT <fs_header>-%target ASSIGNING FIELD-SYMBOL(<fs_txt_data>).
        DATA(ls_txt) = CORRESPONDING ZI_PurchaseOrderTextTP( <fs_txt_data> ).
        ls_txt-PoNumber = <fs_header>-PoNumber.
        TRY. ls_txt-TextUuid = cl_system_uuid=>create_uuid_x16_static( ). CATCH cx_uuid_error. ENDTRY.

        zcl_t_buffer=>add_text_to_buffer( ls_txt ).
        APPEND VALUE #( %cid = <fs_txt_data>-%cid TextUuid = ls_txt-TextUuid ) TO mapped-potext.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_instance_authorizations.
    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY Header
      FIELDS ( PurchOrg ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_po_data).

    LOOP AT lt_po_data INTO DATA(ls_po).
      IF requested_authorizations-%update = if_abap_behv=>mk-on.
        AUTHORITY-CHECK OBJECT 'M_BEST_EKO'
          ID 'EKORG' FIELD ls_po-PurchOrg
          ID 'ACTVT' FIELD '02'.
        APPEND VALUE #( %tky = ls_po-%tky
                        %update = COND #( WHEN sy-subrc = 0 THEN if_abap_behv=>auth-allowed
                                                            ELSE if_abap_behv=>auth-unauthorized ) ) TO result.
      ENDIF.

      IF requested_authorizations-%action-requestDelete = if_abap_behv=>mk-on.
        AUTHORITY-CHECK OBJECT 'M_BEST_EKO'
          ID 'EKORG' FIELD ls_po-PurchOrg
          ID 'ACTVT' FIELD '06'.
        APPEND VALUE #( %tky = ls_po-%tky
                        %action-requestDelete = COND #( WHEN sy-subrc = 0 THEN if_abap_behv=>auth-allowed
                                                                         ELSE if_abap_behv=>auth-unauthorized ) ) TO result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

METHOD validateItems.
*    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
*      ENTITY Header BY \_PoItem
*      FIELDS ( Material ) WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_all_items).
*
*    DATA lt_my_items LIKE lt_all_items.
*
*    LOOP AT keys INTO DATA(ls_key).
*
*      lt_my_items = VALUE #( FOR i IN lt_all_items
*                             WHERE ( %tky-%is_draft = ls_key-%is_draft )
*                             ( i ) ).
*
*      LOOP AT lt_my_items INTO DATA(ls_item)
*           WHERE Material IS NOT INITIAL
*           GROUP BY ( Material = ls_item-Material size = GROUP SIZE )
*           WITHOUT MEMBERS
*           INTO DATA(ls_group).
*
*        IF ls_group-size > 1.
*
*          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-header.
*
*          LOOP AT lt_my_items INTO DATA(ls_bad_item) WHERE Material = ls_group-Material.
*
*            APPEND VALUE #( %tky = ls_bad_item-%tky ) TO failed-poitem.
*
*            APPEND VALUE #(
*                %tky              = ls_bad_item-%tky
*                %msg              = new_message_with_text(
*                                      severity = if_abap_behv_message=>severity-error
*                                      text     = condense( |Material { ls_group-Material } duplicated in this PO!| ) )
*                %element-Material = if_abap_behv=>mk-on
*            ) TO reported-poitem.
*
*          ENDLOOP.
*        ENDIF.
*
*      ENDLOOP.
*    ENDLOOP.
  ENDMETHOD.


  METHOD validateHeaderData.
    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY Header
      FIELDS ( DeliveryDate PoType ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).

    LOOP AT lt_headers INTO DATA(ls_header).

      IF ls_header-PoType IS NOT INITIAL AND
         ls_header-PoType <> 'ZDPO' AND ls_header-PoType <> 'ZIPO'.

        APPEND VALUE #( %tky = ls_header-%tky ) TO failed-header.
        APPEND VALUE #(
            %tky               = ls_header-%tky
            %msg               = new_message_with_text(
                                   severity = if_abap_behv_message=>severity-error
                                   text     = |Order Type must be ZDPO or ZIPO!| )
            %element-PoType = if_abap_behv=>mk-on
        ) TO reported-header.
      ENDIF.

      IF ls_header-DeliveryDate IS NOT INITIAL AND ls_header-DeliveryDate <= lv_today.

        APPEND VALUE #( %tky = ls_header-%tky ) TO failed-header.
        APPEND VALUE #(
            %tky                  = ls_header-%tky
            %msg                  = new_message_with_text(
                                      severity = if_abap_behv_message=>severity-error
                                      text     = |Delivery Date must be in the future!| )
            %element-DeliveryDate = if_abap_behv=>mk-on
        ) TO reported-header.
      ENDIF.

    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_poitem DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR poitem RESULT result.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
    IMPORTING REQUEST requested_authorizations FOR poitem RESULT result.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR poitem RESULT result.

    METHODS update FOR MODIFY
      IMPORTING entities FOR UPDATE poitem.

    METHODS delete FOR MODIFY
      IMPORTING keys FOR DELETE poitem.

    METHODS read FOR READ
      IMPORTING keys FOR READ poitem RESULT result.

    METHODS rba_poheader FOR READ
      IMPORTING keys_rba FOR READ poitem\_poheader FULL result_requested RESULT result LINK association_links.
    METHODS requestdeleteitem FOR MODIFY
      IMPORTING keys FOR ACTION poitem~requestdeleteitem.
    METHODS validateitemdata FOR VALIDATE ON SAVE
      IMPORTING keys FOR poitem~validateitemdata.
    METHODS calculatenetamount FOR DETERMINE ON MODIFY
      IMPORTING keys FOR poitem~calculatenetamount.
    METHODS setunitfrommaterial FOR DETERMINE ON MODIFY
      IMPORTING keys FOR poitem~setunitfrommaterial.
    METHODS validatematerialunique FOR VALIDATE ON SAVE
      IMPORTING keys FOR poitem~validatematerialunique.

ENDCLASS.

CLASS lhc_poitem IMPLEMENTATION.
  METHOD get_global_authorizations.
  ENDMETHOD.
  METHOD get_instance_authorizations.
  ENDMETHOD.
  METHOD get_instance_features.
    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY poitem
        FIELDS ( PoItem )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).
    result = VALUE #( FOR ls_item IN lt_items
    LET lv_lock_state = COND #( WHEN ls_item-PoItem IS NOT INITIAL
                                THEN if_abap_behv=>fc-f-read_only
                                ELSE if_abap_behv=>fc-f-unrestricted )

    IN ( %tky = ls_item-%tky

      %field-Material = lv_lock_state
      %field-Plant    = lv_lock_state
      %field-Unit     = lv_lock_state
      %action-requestDeleteItem = if_abap_behv=>fc-o-enabled
    )
  ).
  ENDMETHOD.

  METHOD update.
    DATA: ls_item_db  TYPE ZI_PurchaseOrderItemTP,
          ls_item_new TYPE ZI_PurchaseOrderItemTP.

    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY Header
      FIELDS ( PurchOrg )
      WITH VALUE #( FOR entity IN entities ( %tky = VALUE #( PoNumber = entity-PoNumber
                                                             %is_draft = entity-%is_draft ) ) )
      RESULT DATA(lt_headers).

    LOOP AT entities ASSIGNING FIELD-SYMBOL(<fs_entity>).

      ASSIGN lt_headers[ PoNumber  = <fs_entity>-PoNumber
                               %is_draft = <fs_entity>-%is_draft ] TO FIELD-SYMBOL(<ls_header>).
      IF sy-subrc <> 0. CONTINUE. ENDIF.

      AUTHORITY-CHECK OBJECT 'M_BEST_EKO'
        ID 'EKORG' FIELD <ls_header>-PurchOrg
        ID 'ACTVT' FIELD '02'.

      IF sy-subrc <> 0.
        APPEND VALUE #( %tky = <fs_entity>-%tky ) TO failed-poitem.
        APPEND VALUE #( %tky = <fs_entity>-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = |You are not authorized to update POs item for this purchasing organization. { <ls_header>-PurchOrg }| )
                      ) TO reported-poitem.
        CONTINUE.
      ENDIF.

      SELECT SINGLE * FROM ZI_PurchaseOrderItemTP
        WHERE PoNumber = @<fs_entity>-PoNumber
          AND PoItem   = @<fs_entity>-PoItem
        INTO @ls_item_db.

      ls_item_new = ls_item_db.

      IF <fs_entity>-%control-Quantity = if_abap_behv=>mk-on.
        ls_item_new-Quantity = <fs_entity>-Quantity.
      ENDIF.

      IF <fs_entity>-%control-NetPrice = if_abap_behv=>mk-on.
        ls_item_new-NetPrice = <fs_entity>-NetPrice.
      ENDIF.

      IF <fs_entity>-%control-NetPriceQuantity = if_abap_behv=>mk-on.
        ls_item_new-NetPriceQuantity = <fs_entity>-NetPriceQuantity.
      ENDIF.

      IF <fs_entity>-%control-StorageLocation = if_abap_behv=>mk-on.
        ls_item_new-StorageLocation = <fs_entity>-StorageLocation.
      ENDIF.

      IF <fs_entity>-%control-IsCompletelyDelivered = if_abap_behv=>mk-on.
        ls_item_new-IsCompletelyDelivered = <fs_entity>-IsCompletelyDelivered.
      ENDIF.

      IF <fs_entity>-%control-OverdelivTolrtdLmtRatioInPct = if_abap_behv=>mk-on.
        ls_item_new-OverdelivTolrtdLmtRatioInPct = <fs_entity>-OverdelivTolrtdLmtRatioInPct.
      ENDIF.

      IF <fs_entity>-%control-UnderdelivTolrtdLmtRatioInPct = if_abap_behv=>mk-on.
        ls_item_new-UnderdelivTolrtdLmtRatioInPct = <fs_entity>-UnderdelivTolrtdLmtRatioInPct.
      ENDIF.

      IF <fs_entity>-%control-ShortText = if_abap_behv=>mk-on.
        ls_item_new-ShortText = <fs_entity>-ShortText.
      ENDIF.

      IF <fs_entity>-%control-TaxCode = if_abap_behv=>mk-on.
        ls_item_new-TaxCode = <fs_entity>-TaxCode.
      ENDIF.

      IF <fs_entity>-%control-CostCenter = if_abap_behv=>mk-on.
        ls_item_new-CostCenter = <fs_entity>-CostCenter.
      ENDIF.

      IF <fs_entity>-%control-GLAccount = if_abap_behv=>mk-on.
        ls_item_new-GLAccount = <fs_entity>-GLAccount.
      ENDIF.

      IF <fs_entity>-%control-DeliveryDate = if_abap_behv=>mk-on.
        ls_item_new-DeliveryDate = <fs_entity>-DeliveryDate.
      ENDIF.

      zcl_t_buffer=>compare_and_log(
        iv_po_number = <fs_entity>-PoNumber
        iv_po_item   = <fs_entity>-PoItem
        is_old_data  = ls_item_db
        is_new_data  = ls_item_new
      ).

      zcl_t_buffer=>add_item_change_buffer( ls_item_new ).

    ENDLOOP.
  ENDMETHOD.

  METHOD delete.
  ENDMETHOD.

  METHOD read.
  ENDMETHOD.

  METHOD rba_poheader.
  ENDMETHOD.

*  This section configures the Item-Level Custom Deletion, a specialized action
* used to remove line items while simultaneously generating a mandatory audit log for change traceability.
  METHOD requestDeleteItem.
    DATA: lt_log_create TYPE TABLE FOR CREATE ZI_PurchaseOrderTP\_PoChangeLog.
    GET TIME STAMP FIELD DATA(lv_ts).
    LOOP AT keys INTO DATA(ls_key).
* This section configures the Unique Identifier Generation, a technical routine
* used to assign a globally unique ID (UUID) to the audit record for consistent database referencing.
      TRY.
          DATA(lv_uuid) = cl_system_uuid=>create_uuid_x16_static( ).
        CATCH cx_uuid_error.
          "handle exception
      ENDTRY.

* This section configures the Audit Metadata Mapping, a routine
* used to structure the change log information, including the deletion justification captured from the user-input parameter.
      APPEND VALUE #(
        %tky-%is_draft = ls_key-%is_draft
        PoNumber       = ls_key-PoNumber
        %target = VALUE #( (
          %is_draft    = ls_key-%is_draft
          %cid         = lv_uuid
          LogID        = lv_uuid
          PoItem       = ls_key-PoItem
          FieldName    = 'PO_ITEM'
          OldValue     = 'ACTIVE'
          NewValue     = 'DELETED'
          ChangeReason = ls_key-%param-Reason
          ChangedBy    = sy-uname
          ChangedAt    = lv_ts
          %control     = VALUE #( LogID = if_abap_behv=>mk-on PoItem = if_abap_behv=>mk-on
                                  FieldName = if_abap_behv=>mk-on
                                  OldValue = if_abap_behv=>mk-on
                                  NewValue = if_abap_behv=>mk-on
                                  ChangeReason = if_abap_behv=>mk-on ChangedBy = if_abap_behv=>mk-on
          ChangedAt = if_abap_behv=>mk-on )
        ) )
      ) TO lt_log_create.

* This section configures the Transactional Feedback, a framework operation
* used to notify the Fiori UI of successful staging and provide user confirmation messages.
      APPEND VALUE #( %tky = ls_key-%tky %cid = ls_key-%cid_ref ) TO mapped-poitem.
*      APPEND VALUE #( %tky = ls_key-%tky %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success text = 'Đã xóa dòng hàng.' ) ) TO reported-poitem.
    ENDLOOP.

* This section configures the Transactional EML Execution, a framework-driven process
* used to atomically create the audit trail and remove the target line item from the draft session.
    IF lt_log_create IS NOT INITIAL.
      MODIFY ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
        ENTITY Header
          CREATE BY \_PoChangeLog FROM lt_log_create
        ENTITY poitem
          DELETE FROM CORRESPONDING #( keys ).
    ENDIF.
  ENDMETHOD.


* This section configures the Item Validation Engine, a pre-persistence routine
* used to enforce mandatory data requirements before the transaction is finalized.
  METHOD validateItemData.

* This section configures the Validation Macro, a reusable code template
* used to streamline mandatory field checks by automatically populating
* the 'failed' and 'reported' structures upon detection of initial values.
    DEFINE _validate_mandatory.
      IF ls_item-&1 IS INITIAL.
        APPEND VALUE #( %tky = ls_item-%tky ) TO failed-poitem.
        APPEND VALUE #( %tky = ls_item-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = &2 )
                        %element-&1 = if_abap_behv=>mk-on ) TO reported-poitem.
      ENDIF.
    END-OF-DEFINITION.

* This section configures the Local Buffer Retrieval, a query operation
* used to fetch the latest state of the line items from the transactional
* draft/buffer for comprehensive attribute evaluation.
    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY PoItem
        FIELDS ( Material Plant Unit Quantity NetPrice ShortText )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

* This section configures the Mandatory Enforcement Loop, a sequential process
* used to apply business rules across all target line items, ensuring
* that critical fields such as Material, Plant, and Pricing are fully populated.
    LOOP AT lt_items INTO DATA(ls_item).

      _validate_mandatory Material 'Material Number is mandatory!'.
      _validate_mandatory Plant    'Plant/Warehouse is required!'.
      _validate_mandatory Unit     'Unit of Measure cannot be empty!'.
      _validate_mandatory Quantity 'Please enter Quantity!'.
      _validate_mandatory NetPrice 'Net Price must be provided!'.
      "_validate_mandatory DeliveryDate 'Please enter Delivery Date!'.

      IF ls_item-Material IS NOT INITIAL.
        DATA lv_matnr TYPE matnr.

        CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
          EXPORTING
            input        = ls_item-Material
          IMPORTING
            output       = lv_matnr
          EXCEPTIONS
            length_error = 1
            OTHERS       = 2.

        IF sy-subrc <> 0.
          lv_matnr = ls_item-Material.
        ENDIF.

        SELECT SINGLE mara~bstme, mara~meins, makt~maktx
          FROM mara
          LEFT OUTER JOIN makt ON mara~matnr = makt~matnr AND makt~spras = @sy-langu
          WHERE mara~matnr = @lv_matnr
          INTO @DATA(ls_mat_data).

        IF sy-subrc = 0.
          DATA(lv_expected_unit_int) = COND #( WHEN ls_mat_data-bstme IS NOT INITIAL THEN ls_mat_data-bstme ELSE ls_mat_data-meins ).
          DATA(lv_expected_text) = ls_mat_data-maktx.


          DATA lv_expected_unit_ext TYPE msehi.
          CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
            EXPORTING
              input          = lv_expected_unit_int
            IMPORTING
              output         = lv_expected_unit_ext
            EXCEPTIONS
              unit_not_found = 1
              OTHERS         = 2.
          IF sy-subrc <> 0.
            lv_expected_unit_ext = lv_expected_unit_int.
          ENDIF.


          IF ls_item-Unit IS NOT INITIAL AND ls_item-Unit <> lv_expected_unit_int.
            APPEND VALUE #( %tky = ls_item-%tky ) TO failed-poitem.
            APPEND VALUE #( %tky = ls_item-%tky
                            %msg = new_message_with_text(
                                     severity = if_abap_behv_message=>severity-error
                                     text     = |Unit must be '{ lv_expected_unit_ext }' for Material { ls_item-Material }| )
                            %element-Unit = if_abap_behv=>mk-on ) TO reported-poitem.
          ENDIF.

          IF ls_item-ShortText IS NOT INITIAL AND ls_item-ShortText <> lv_expected_text.
            APPEND VALUE #( %tky = ls_item-%tky ) TO failed-poitem.
            APPEND VALUE #( %tky = ls_item-%tky
                            %msg = new_message_with_text(
                                     severity = if_abap_behv_message=>severity-error
                                     text     = |Description must match Material Master: "{ lv_expected_text }"| )
                            %element-ShortText = if_abap_behv=>mk-on ) TO reported-poitem.
          ENDIF.

        ELSE.
          APPEND VALUE #( %tky = ls_item-%tky ) TO failed-poitem.
          APPEND VALUE #( %tky = ls_item-%tky
                          %msg = new_message_with_text(
                                   severity = if_abap_behv_message=>severity-error
                                   text     = |Material { ls_item-Material } does not exist!| )
                          %element-Material = if_abap_behv=>mk-on ) TO reported-poitem.
        ENDIF.
      ENDIF.

    ENDLOOP.
  ENDMETHOD.


  METHOD calculateNetAmount.
    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY PoItem
        FIELDS ( Quantity NetPrice NetPriceQuantity )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    MODIFY ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY PoItem
        UPDATE FIELDS ( NetAmount )
        WITH VALUE #( FOR ls_item IN lt_items
          LET lv_peinh = COND bprei( WHEN ls_item-NetPriceQuantity > 0
                                     THEN ls_item-NetPriceQuantity
                                     ELSE 1 ) IN
          ( %tky      = ls_item-%tky
            NetAmount = ls_item-Quantity * ls_item-NetPrice / lv_peinh ) )
      REPORTED DATA(lt_reported).
  ENDMETHOD.


  METHOD setUnitFromMaterial.
    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY PoItem
        FIELDS ( Material Unit ShortText )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    DELETE lt_items WHERE Material IS INITIAL.
    IF lt_items IS INITIAL. RETURN. ENDIF.

    DATA: lt_update TYPE TABLE FOR UPDATE ZI_PurchaseOrderItemTP,
          lv_matnr  TYPE matnr.

    LOOP AT lt_items INTO DATA(ls_item).

      CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
        EXPORTING
          input        = ls_item-Material
        IMPORTING
          output       = lv_matnr
        EXCEPTIONS
          length_error = 1
          OTHERS       = 2.

      IF sy-subrc <> 0.
        lv_matnr = ls_item-Material.
      ENDIF.


      SELECT SINGLE mara~bstme, mara~meins, makt~maktx
        FROM mara
        LEFT OUTER JOIN makt ON mara~matnr = makt~matnr AND makt~spras = @sy-langu
        WHERE mara~matnr = @lv_matnr
        INTO @DATA(ls_mat_data).

      IF sy-subrc = 0.
        DATA(lv_unit) = COND #( WHEN ls_mat_data-bstme IS NOT INITIAL THEN ls_mat_data-bstme ELSE ls_mat_data-meins ).
        DATA(lv_text) = ls_mat_data-maktx.


        DATA(lv_need_update) = abap_false.
        DATA ls_upd LIKE LINE OF lt_update.
        CLEAR ls_upd.
        ls_upd-%tky = ls_item-%tky.


        IF ls_item-Unit <> lv_unit.
          ls_upd-Unit = lv_unit.
          ls_upd-%control-Unit = if_abap_behv=>mk-on.
          lv_need_update = abap_true.
        ENDIF.


        IF ls_item-ShortText <> lv_text AND lv_text IS NOT INITIAL.
          ls_upd-ShortText = lv_text.
          ls_upd-%control-ShortText = if_abap_behv=>mk-on.
          lv_need_update = abap_true.
        ENDIF.


        IF lv_need_update = abap_true.
          APPEND ls_upd TO lt_update.
        ENDIF.

      ELSE.
        APPEND VALUE #(
          %tky = ls_item-%tky
          %msg = new_message_with_text( severity = if_abap_behv_message=>severity-warning
                                        text     = |Material '{ ls_item-Material }' does not exist| )
          %element-Material = if_abap_behv=>mk-on
        ) TO reported-poitem.
      ENDIF.

    ENDLOOP.


    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
        ENTITY PoItem
          UPDATE FIELDS ( Unit ShortText ) WITH lt_update
        REPORTED DATA(lt_reported).

      LOOP AT lt_reported-poitem INTO DATA(ls_rep).
        APPEND CORRESPONDING #( ls_rep ) TO reported-poitem.
      ENDLOOP.
    ENDIF.

  ENDMETHOD.


METHOD validateMaterialUnique.
    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY poitem FIELDS ( Material PoItem )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_changed_items).

    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY poitem BY \_PoHeader
      FIELDS ( PoNumber ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).


    SORT lt_headers BY %tky.
    DELETE ADJACENT DUPLICATES FROM lt_headers COMPARING %tky.


    READ ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
      ENTITY Header BY \_PoItem
      FIELDS ( Material PoItem ) WITH CORRESPONDING #( lt_headers )
      RESULT DATA(lt_all_po_items).


    DATA lt_reported_mat TYPE STANDARD TABLE OF string WITH DEFAULT KEY.

    LOOP AT lt_changed_items INTO DATA(ls_item) WHERE Material IS NOT INITIAL.

      DATA(lv_duplicate_count) = 0.
      LOOP AT lt_all_po_items INTO DATA(ls_check) WHERE Material = ls_item-Material.
        lv_duplicate_count += 1.
      ENDLOOP.

      IF lv_duplicate_count > 1.
        APPEND VALUE #( %tky = ls_item-%tky ) TO failed-poitem.

        DATA(lv_mat_str) = CONV string( ls_item-Material ).


        IF NOT line_exists( lt_reported_mat[ table_line = lv_mat_str ] ).

          APPEND lv_mat_str TO lt_reported_mat. " Ghi nhớ lại là đã báo lỗi mã này

          APPEND VALUE #(
              %tky              = ls_item-%tky
              %msg              = new_message_with_text(
                                    severity = if_abap_behv_message=>severity-error
                                    text     = condense( |Material { ls_item-Material } is duplicated| ) )
              %element-Material = if_abap_behv=>mk-on
          ) TO reported-poitem.

        ELSE.

          APPEND VALUE #(
              %tky              = ls_item-%tky
              %element-Material = if_abap_behv=>mk-on
          ) TO reported-poitem.
        ENDIF.

      ENDIF.

    ENDLOOP.
  ENDMETHOD.


ENDCLASS.

CLASS lsc_zi_purchaseordertp DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.

    METHODS finalize REDEFINITION.

    METHODS check_before_save REDEFINITION.

    METHODS adjust_numbers REDEFINITION.

    METHODS save REDEFINITION.

    METHODS cleanup REDEFINITION.

    METHODS cleanup_finalize REDEFINITION.

ENDCLASS.

CLASS lsc_zi_purchaseordertp IMPLEMENTATION.

  METHOD finalize.
  ENDMETHOD.

  METHOD check_before_save.
  ENDMETHOD.


  METHOD adjust_numbers.
    DATA: lt_mapping TYPE zcl_t_buffer=>tt_mapping,
          lt_msg     TYPE bapiret2_t.

    zcl_t_buffer=>create_po_via_bapi(
      IMPORTING
        et_mapping = lt_mapping
        et_msg     = lt_msg
    ).
    LOOP AT lt_mapping INTO DATA(ls_map).
      APPEND VALUE #(
                         %tmp = VALUE #( PoNumber = ls_map-pid )
                         PoNumber = ls_map-real_no ) TO mapped-header.
    ENDLOOP.

    LOOP AT lt_msg INTO DATA(ls_msg) WHERE type = 'E' OR type = 'A'.
      APPEND VALUE #(        %msg     = new_message(
                             id       = ls_msg-id
                             number   = ls_msg-number
                             v1       = ls_msg-message_v1
                             severity = if_abap_behv_message=>severity-error ) ) TO reported-header.
    ENDLOOP.

  ENDMETHOD.

  METHOD save.
    DATA: lt_msg TYPE bapiret2_t.

    zcl_t_buffer=>update_po_via_bapi( IMPORTING et_msg = lt_msg ).
    zcl_t_buffer=>save_log_db( ).

    zcl_t_buffer=>process_attachments_and_texts( ).

    LOOP AT lt_msg INTO DATA(ls_msg) WHERE type = 'E' OR type = 'A'.
      APPEND VALUE #(
        %msg = new_message(
           id       = ls_msg-id
           number   = ls_msg-number
           v1       = ls_msg-message_v1
           severity = if_abap_behv_message=>severity-error
        )
      ) TO reported-header.
    ENDLOOP.
  ENDMETHOD.

  METHOD cleanup.
    zcl_t_buffer=>cleanup( ).
  ENDMETHOD.

  METHOD cleanup_finalize.
  ENDMETHOD.

ENDCLASS.

CLASS zcl_t_buffer IMPLEMENTATION.

  METHOD add_header_change_buffer.
    READ TABLE mt_header_change
         WITH KEY PoNumber = is_header-PoNumber
         TRANSPORTING NO FIELDS.

    IF sy-subrc = 0.
    ELSE.
      APPEND is_header TO mt_header_change.
    ENDIF.
  ENDMETHOD.

  METHOD add_item_change_buffer.
    READ TABLE mt_item_change
         WITH KEY PoNumber = is_item-PoNumber
                  PoItem   = is_item-PoItem
         TRANSPORTING NO FIELDS.

    IF sy-subrc = 0.
      MODIFY mt_item_change FROM is_item INDEX sy-tabix.
    ELSE.
      APPEND is_item TO mt_item_change.
    ENDIF.

  ENDMETHOD.

  METHOD add_item_to_buffer.
    APPEND is_item TO mt_item_create.


    DATA: lv_ts   TYPE timestampl,
          lv_uuid TYPE sysuuid_x16.

    GET TIME STAMP FIELD lv_ts.
    TRY. lv_uuid = cl_system_uuid=>create_uuid_x16_static( ). CATCH cx_uuid_error. ENDTRY.


    DATA(lv_new_value) = |Created Item { is_item-PoItem }|.

    APPEND VALUE #(
      log_id        = lv_uuid
      po_number     = is_item-PoNumber
      po_item       = is_item-PoItem
      field_name    = 'PO_ITEM'
      old_value     = ''

      new_value     = lv_new_value  "
      change_reason = 'Added via Edit'
      changed_by    = sy-uname
      changed_at    = lv_ts
    ) TO mt_log_create.

  ENDMETHOD.

  METHOD cleanup.
    CLEAR: mt_header_create, mt_item_create, mt_po_delete, mt_header_change, mt_item_change, mt_po_delete,
           mt_item_delete, mt_log_create .
    CLEAR: mt_text_create, mt_text_change, mt_text_delete, mt_attach_create, mt_attach_change, mt_attach_delete.
  ENDMETHOD.



  METHOD create_po_via_bapi.
    DATA: lv_po_number      TYPE bapimepoheader-po_number,
          ls_header_bapi    TYPE bapimepoheader,
          ls_header_bapix   TYPE bapimepoheaderx,

          lt_items_bapi     TYPE TABLE OF bapimepoitem,
          lt_items_bapix    TYPE TABLE OF bapimepoitemx,

          lt_return         TYPE TABLE OF bapiret2,

          lt_schedule_bapi  TYPE TABLE OF bapimeposchedule,
          lt_schedule_bapix TYPE TABLE OF bapimeposchedulx,

          lt_account_bapi   TYPE TABLE OF bapimepoaccount,
          lt_account_bapix  TYPE TABLE OF bapimepoaccountx.

    DATA: lt_bapi_text TYPE TABLE OF bapimepotextheader,
          lv_text_len  TYPE i,
          lv_text_off  TYPE i,
          lv_chunk     TYPE i.

    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).
    DATA(lv_skip_bapi) = abap_false.

    CLEAR lt_bapi_text.

    IF mt_header_create IS NOT INITIAL.
      LOOP AT mt_header_create INTO DATA(ls_h).
        CLEAR: ls_header_bapi, ls_header_bapix, lt_items_bapi, lt_items_bapix, lv_po_number, lt_schedule_bapi,
        lt_schedule_bapix, lt_account_bapi, lt_account_bapix.
        ls_header_bapi-comp_code   = ls_h-CompanyCode.
        ls_header_bapix-comp_code  = abap_true.
        ls_header_bapi-purch_org   = ls_h-PurchOrg.
        ls_header_bapix-purch_org  = abap_true.
        ls_header_bapi-pur_group   = ls_h-PurchGroup.
        ls_header_bapix-pur_group  = abap_true.
        ls_header_bapi-doc_type    = ls_h-PoType.
        ls_header_bapix-doc_type   = abap_true.
        DATA(lv_doc_date) = ls_h-PoDate.
        IF lv_doc_date IS INITIAL.
          lv_doc_date = sy-datum.
        ENDIF.
        ls_header_bapi-doc_date    = lv_doc_date.
        ls_header_bapix-doc_date   = abap_true.
        ls_header_bapi-vendor      = |{ ls_h-Supplier ALPHA = IN }|.
        ls_header_bapix-vendor     = abap_true.

        DATA: lv_auto_currency TYPE waers.
        lv_auto_currency = ls_h-DocumentCurrency.

        IF lv_auto_currency IS INITIAL.
          READ TABLE mt_item_create INTO DATA(ls_first_item) WITH KEY PoNumber = ls_h-PoNumber.
          IF sy-subrc = 0.
          ENDIF.
        ENDIF.

        IF lv_auto_currency IS INITIAL.
          SELECT SINGLE waers FROM lfm1
            WHERE lifnr = @ls_h-Supplier
              AND ekorg = @ls_h-PurchOrg
            INTO @lv_auto_currency.
        ENDIF.

        IF lv_auto_currency IS INITIAL.
          SELECT SINGLE waers FROM t001
            WHERE bukrs = @ls_h-CompanyCode
            INTO @lv_auto_currency.
        ENDIF.

        ls_header_bapi-currency    = lv_auto_currency.
        ls_header_bapix-currency   = COND #( WHEN lv_auto_currency IS NOT INITIAL THEN abap_true ELSE abap_false ).

        ls_header_bapi-pmnttrms    = ls_h-PaymentTerms.
        ls_header_bapix-pmnttrms   = COND #( WHEN ls_h-PaymentTerms IS NOT INITIAL THEN abap_true ELSE abap_false ).

        LOOP AT mt_item_create INTO DATA(ls_item) WHERE PoNumber = ls_h-PoNumber.

          APPEND VALUE #(
            po_item       = ls_item-PoItem
            material      = |{ ls_item-Material ALPHA = IN }|
            short_text    = ls_item-ShortText
            matl_group    = ls_item-MaterialGroup
            vend_mat      = ls_item-SupplierMaterialNumber
            plant         = ls_item-Plant
            stge_loc      = ls_item-StorageLocation
            quantity      = ls_item-Quantity
            po_unit       = |{ ls_item-Unit ALPHA = IN }|
            net_price = ls_item-NetPrice * 100
            price_unit    = COND #( WHEN ls_item-NetPriceQuantity > 0 THEN ls_item-NetPriceQuantity ELSE 1 )
            po_price      = '2'
            tax_code      = ls_item-TaxCode
            gr_ind        = COND #( WHEN ls_item-GoodsReceiptIsExpected IS NOT INITIAL THEN
                                         ls_item-GoodsReceiptIsExpected ELSE abap_true )
            gr_non_val    = ls_item-GoodsReceiptIsNonValuated
            ir_ind        = COND #( WHEN ls_item-InvoiceIsExpected IS NOT INITIAL THEN
                                         ls_item-InvoiceIsExpected ELSE abap_true )
            gr_basediv    = COND #( WHEN ls_item-InvoiceIsGoodsReceiptBased IS NOT INITIAL THEN
                                         ls_item-InvoiceIsGoodsReceiptBased ELSE abap_true )

            unlimited_dlv = ls_item-UnlimitedOverdeliveryIsAllowed
            over_dlv_tol  = ls_item-OverdelivTolrtdLmtRatioInPct
            under_dlv_tol = ls_item-UnderdelivTolrtdLmtRatioInPct
            preq_no       = |{ ls_item-PurchaseRequisition ALPHA = IN }|
            preq_item     = ls_item-PurchaseRequisitionItem
            acctasscat    = ls_item-AccountAssignmentCategory

          ) TO lt_items_bapi.

          APPEND VALUE #(
            po_item       = ls_item-PoItem

            material      = COND #( WHEN ls_item-Material IS NOT INITIAL THEN abap_true ELSE abap_false )
            short_text    = COND #( WHEN ls_item-ShortText IS NOT INITIAL THEN abap_true ELSE abap_false )
            matl_group    = COND #( WHEN ls_item-MaterialGroup IS NOT INITIAL THEN abap_true ELSE abap_false )
            vend_mat      = COND #( WHEN ls_item-SupplierMaterialNumber IS NOT INITIAL THEN abap_true ELSE abap_false )

            plant         = abap_true
            stge_loc      = COND #( WHEN ls_item-StorageLocation IS NOT INITIAL THEN abap_true ELSE abap_false )

            quantity      = abap_true
            po_unit       = abap_true

            net_price     = abap_true
            price_unit    = abap_true
            po_price      = abap_true
            tax_code      = COND #( WHEN ls_item-TaxCode IS NOT INITIAL THEN abap_true ELSE abap_false )

            gr_ind        = abap_true
            gr_non_val    = abap_true
            ir_ind        = abap_true
            gr_basediv    = abap_true

            unlimited_dlv = abap_true
            over_dlv_tol  = abap_true
            under_dlv_tol = abap_true

            preq_no       = COND #( WHEN ls_item-PurchaseRequisition IS NOT INITIAL THEN abap_true ELSE abap_false )
            preq_item     = COND #( WHEN ls_item-PurchaseRequisitionItem IS NOT INITIAL THEN abap_true ELSE abap_false )

            acctasscat    = COND #( WHEN ls_item-AccountAssignmentCategory IS NOT INITIAL THEN abap_true ELSE abap_false )
          ) TO lt_items_bapix.

          DATA(lv_del_date) = COND #( WHEN ls_h-DeliveryDate IS NOT INITIAL THEN ls_h-DeliveryDate
                                      WHEN ls_item-DeliveryDate IS NOT INITIAL THEN ls_item-DeliveryDate
                                      ELSE lv_doc_date ).




          APPEND VALUE #(
            po_item        = ls_item-PoItem
            sched_line     = '0001'
            delivery_date  = lv_del_date
            quantity       = ls_item-Quantity
          ) TO lt_schedule_bapi.

          APPEND VALUE #(
            po_item        = ls_item-PoItem
            sched_line     = '0001'
            delivery_date  = abap_true
            quantity       = abap_true
          ) TO lt_schedule_bapix.

          IF ls_item-AccountAssignmentCategory IS NOT INITIAL.
            APPEND VALUE #(
              po_item    = ls_item-PoItem
              serial_no  = '01'
              gl_account = |{ ls_item-GLAccount ALPHA = IN }|
              costcenter = |{ ls_item-CostCenter ALPHA = IN }|
            ) TO lt_account_bapi.

            APPEND VALUE #(
              po_item    = ls_item-PoItem
              serial_no  = '01'
              gl_account = abap_true
              costcenter = abap_true
            ) TO lt_account_bapix.
          ENDIF.

        ENDLOOP.

        DATA(lt_all_texts) = mt_text_create.
        APPEND LINES OF mt_text_change TO lt_all_texts.

        LOOP AT lt_all_texts INTO DATA(ls_txt) WHERE PoNumber = ls_h-PoNumber.
          IF ls_txt-TextContent IS INITIAL. CONTINUE. ENDIF.
          lv_text_len = strlen( ls_txt-TextContent ).
          lv_text_off = 0.
          WHILE lv_text_off < lv_text_len.
            lv_chunk = 132.
            IF lv_text_len - lv_text_off < 132. lv_chunk = lv_text_len - lv_text_off. ENDIF.
            APPEND VALUE #(
              po_number = ''
              po_item   = ''
              text_id   = ls_txt-TextId
              text_form = '*'
              text_line = ls_txt-TextContent+lv_text_off(lv_chunk)
            ) TO lt_bapi_text.
            lv_text_off = lv_text_off + lv_chunk.
          ENDWHILE.
        ENDLOOP.


        CALL FUNCTION 'BAPI_PO_CREATE1'
          EXPORTING
            poheader         = ls_header_bapi
            poheaderx        = ls_header_bapix
          IMPORTING
            exppurchaseorder = lv_po_number
          TABLES
            return           = lt_return
            poitem           = lt_items_bapi
            poitemx          = lt_items_bapix
            poschedule       = lt_schedule_bapi
            poschedulex      = lt_schedule_bapix
            poaccount        = lt_account_bapi
            poaccountx       = lt_account_bapix
            potextheader     = lt_bapi_text.

        IF lv_po_number IS NOT INITIAL.

          APPEND VALUE #( pid = ls_h-PoNumber real_no = lv_po_number  ) TO et_mapping.

          LOOP AT mt_text_create ASSIGNING FIELD-SYMBOL(<fs_txt>) WHERE PoNumber = ls_h-PoNumber.
            <fs_txt>-PoNumber = lv_po_number.
          ENDLOOP.

          LOOP AT mt_attach_create ASSIGNING FIELD-SYMBOL(<fs_att>) WHERE PoNumber = ls_h-PoNumber.
            <fs_att>-PoNumber = lv_po_number.
          ENDLOOP.

          LOOP AT mt_log_create ASSIGNING FIELD-SYMBOL(<fs_log>) WHERE po_number = ls_h-PoNumber.
            <fs_log>-po_number = lv_po_number.
          ENDLOOP.

          LOOP AT mt_text_change ASSIGNING FIELD-SYMBOL(<fs_txt_c>) WHERE PoNumber = ls_h-PoNumber.
            <fs_txt_c>-PoNumber = lv_po_number.
          ENDLOOP.
          LOOP AT mt_attach_change ASSIGNING FIELD-SYMBOL(<fs_att_c>) WHERE PoNumber = ls_h-PoNumber.
            <fs_att_c>-PoNumber = lv_po_number.
          ENDLOOP.

          DELETE mt_item_create   WHERE PoNumber = ls_h-PoNumber.
          DELETE mt_header_change WHERE PoNumber = ls_h-PoNumber.
          DELETE mt_item_change   WHERE PoNumber = ls_h-PoNumber.

        ELSE.
          APPEND LINES OF lt_return TO et_msg.
        ENDIF.

      ENDLOOP.
    ENDIF.

  ENDMETHOD.

  METHOD create_po_buffer.
    APPEND is_header TO mt_header_create.
    APPEND LINES OF is_items TO mt_item_create.

  ENDMETHOD.

  METHOD compare_and_log.
    DATA: lo_struct  TYPE REF TO cl_abap_structdescr,
          lv_old_str TYPE string,
          lv_new_str TYPE string.

    DATA lv_ts TYPE timestampl.
    GET TIME STAMP FIELD lv_ts.

    FIELD-SYMBOLS: <fs_old> TYPE any, <fs_new> TYPE any.

    lo_struct ?= cl_abap_typedescr=>describe_by_data( is_new_data ).
    LOOP AT lo_struct->components INTO DATA(ls_comp).
      IF ls_comp-name = 'MANDT' OR ls_comp-name = 'LOCALLASTCHANGEDAT' OR ls_comp-name = 'LOCAL_LAST_CHANGED_AT'.
        CONTINUE.
      ENDIF.

      ASSIGN COMPONENT ls_comp-name OF STRUCTURE is_old_data TO <fs_old>.
      ASSIGN COMPONENT ls_comp-name OF STRUCTURE is_new_data TO <fs_new>.

      IF <fs_old> IS ASSIGNED AND <fs_new> IS ASSIGNED AND <fs_old> <> <fs_new>.
        lv_old_str = |{ <fs_old> }|.
        lv_new_str = |{ <fs_new> }|.

        DATA(lv_auto_reason) = |Changed { ls_comp-name }|.

        TRY.
            APPEND VALUE #(
              log_id        = cl_system_uuid=>create_uuid_x16_static( )
              po_number     = iv_po_number
              po_item       = iv_po_item
              field_name    = ls_comp-name
              old_value     = lv_old_str
              new_value     = lv_new_str
              change_reason = lv_auto_reason
              changed_by    = sy-uname
              changed_at    = lv_ts
            ) TO mt_log_create.
          CATCH cx_uuid_error.
        ENDTRY.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD update_po_via_bapi.
    DATA: lv_doc_date     TYPE bapimepoheader-doc_date,
          ls_header_bapi  TYPE bapimepoheader,
          ls_header_bapix TYPE bapimepoheaderx,
          lt_items        TYPE TABLE OF bapimepoitem,
          lt_itemsx       TYPE TABLE OF bapimepoitemx,
          lt_return       TYPE TABLE OF bapiret2,
          lt_all_pos      TYPE TABLE OF ebeln,
          lt_schedule     TYPE TABLE OF bapimeposchedule,
          lt_schedulex    TYPE TABLE OF bapimeposchedulx,
          lt_account      TYPE TABLE OF bapimepoaccount,
          lt_accountx     TYPE TABLE OF bapimepoaccountx,
          lt_bapi_text    TYPE TABLE OF bapimepotextheader.

    DATA: lv_text_len TYPE i,
          lv_text_off TYPE i,
          lv_chunk    TYPE i,
          ls_ekpo_db  TYPE ekpo,
          lv_ebeln_db TYPE ebeln.


    LOOP AT mt_header_change INTO DATA(h). APPEND h-PoNumber TO lt_all_pos. ENDLOOP.
    LOOP AT mt_item_change   INTO DATA(i). APPEND i-PoNumber TO lt_all_pos. ENDLOOP.
    LOOP AT mt_item_delete   INTO DATA(d). APPEND d-PoNumber TO lt_all_pos. ENDLOOP.
    LOOP AT mt_po_delete     INTO DATA(p). APPEND p-real_no  TO lt_all_pos. ENDLOOP.
    LOOP AT mt_item_create   INTO DATA(c). APPEND c-PoNumber TO lt_all_pos. ENDLOOP.
    LOOP AT mt_text_create INTO DATA(t_c). APPEND t_c-PoNumber TO lt_all_pos. ENDLOOP.
    LOOP AT mt_text_change INTO DATA(t_u). APPEND t_u-PoNumber TO lt_all_pos. ENDLOOP.

    SORT lt_all_pos.
    DELETE ADJACENT DUPLICATES FROM lt_all_pos.

    LOOP AT lt_all_pos INTO DATA(lv_po).
      CLEAR: ls_header_bapi, ls_header_bapix, lt_items, lt_itemsx, lt_return,
             lt_schedule, lt_schedulex, lt_account, lt_accountx, lt_bapi_text.

      lv_ebeln_db = |{ lv_po ALPHA = IN }|.
      ls_header_bapi-po_number = lv_ebeln_db.


      READ TABLE mt_header_change INTO DATA(ls_h) WITH KEY PoNumber = lv_po.
      IF sy-subrc = 0.
        IF ls_h-PoDate IS NOT INITIAL.
          ls_header_bapi-doc_date  = ls_h-PoDate.
          ls_header_bapix-doc_date = abap_true.
          lv_doc_date = ls_h-PoDate.
        ENDIF.
      ENDIF.

      IF line_exists( mt_po_delete[ real_no = lv_po ] ).
        ls_header_bapi-delete_ind  = 'L'.
        ls_header_bapix-delete_ind = abap_true.
      ENDIF.


      DATA(lv_mass_delivery_date) = ls_h-DeliveryDate.
      IF lv_mass_delivery_date IS NOT INITIAL.
        SELECT ebelp FROM ekpo WHERE ebeln = @lv_ebeln_db INTO TABLE @DATA(lt_all_existing_items).
        LOOP AT lt_all_existing_items INTO DATA(ls_exist_item).
          APPEND VALUE #( po_item       = ls_exist_item-ebelp
                          sched_line    = '0001'
                          delivery_date = lv_mass_delivery_date ) TO lt_schedule.

          APPEND VALUE #( po_item       = ls_exist_item-ebelp
                          sched_line    = '0001'
                          po_itemx      = abap_true
                          sched_linex   = abap_true
                          delivery_date = abap_true ) TO lt_schedulex.
        ENDLOOP.
      ENDIF.


      LOOP AT mt_item_change INTO DATA(ls_i) WHERE PoNumber = lv_po.
        CLEAR: ls_ekpo_db.
        SELECT SINGLE * FROM ekpo WHERE ebeln = @lv_ebeln_db AND ebelp = @ls_i-PoItem INTO @ls_ekpo_db.

        APPEND VALUE #(
          po_item    = ls_i-PoItem
          quantity   = ls_i-Quantity
          net_price  = ls_i-NetPrice
          price_unit = COND #( WHEN ls_i-NetPriceQuantity > 0 THEN ls_i-NetPriceQuantity ELSE 1 )
          po_price   = '2'
          plant      = ls_i-Plant
          stge_loc   = ls_i-StorageLocation
          short_text = ls_i-ShortText
        ) TO lt_items.

        APPEND VALUE #(
          po_item    = ls_i-PoItem
          po_itemx   = abap_true
          quantity   = COND #( WHEN ls_i-Quantity <> ls_ekpo_db-menge THEN abap_true ELSE abap_false )
          net_price  = COND #( WHEN ls_i-NetPrice <> ls_ekpo_db-netpr THEN abap_true ELSE abap_false )
          price_unit = COND #( WHEN ls_i-NetPrice <> ls_ekpo_db-netpr THEN abap_true ELSE abap_false )
          po_price   = COND #( WHEN ls_i-NetPrice <> ls_ekpo_db-netpr THEN abap_true ELSE abap_false )
          plant      = COND #( WHEN ls_i-Plant <> ls_ekpo_db-werks THEN abap_true ELSE abap_false )
          stge_loc   = COND #( WHEN ls_i-StorageLocation <> ls_ekpo_db-lgort THEN abap_true ELSE abap_false )
          short_text = COND #( WHEN ls_i-ShortText <> ls_ekpo_db-txz01 THEN abap_true ELSE abap_false )
        ) TO lt_itemsx.
      ENDLOOP.


      LOOP AT mt_item_delete INTO DATA(ls_del) WHERE PoNumber = lv_po.
        APPEND VALUE #( po_item = ls_del-PoItem delete_ind = 'L' ) TO lt_items.
        APPEND VALUE #( po_item = ls_del-PoItem po_itemx = abap_true delete_ind = abap_true ) TO lt_itemsx.
      ENDLOOP.


      LOOP AT mt_item_create INTO DATA(ls_new) WHERE PoNumber = lv_po.
        APPEND VALUE #(
          po_item       = ls_new-PoItem
          material      = |{ ls_new-Material ALPHA = IN }|
          short_text    = ls_new-ShortText
          plant         = ls_new-Plant
          stge_loc      = ls_new-StorageLocation
          quantity      = ls_new-Quantity
          po_unit       = |{ ls_new-Unit ALPHA = IN }|
          net_price     = ls_new-NetPrice
          price_unit    = COND #( WHEN ls_new-NetPriceQuantity > 0 THEN ls_new-NetPriceQuantity ELSE 1 )
          po_price      = '2'
          matl_group    = ls_new-MaterialGroup
          acctasscat    = ls_new-AccountAssignmentCategory
        ) TO lt_items.

        APPEND VALUE #(
          po_item       = ls_new-PoItem
          po_itemx      = abap_true
          material      = abap_true
          short_text    = abap_true
          plant         = abap_true
          stge_loc      = abap_true
          quantity      = abap_true
          po_unit       = abap_true
          net_price     = abap_true
          price_unit    = abap_true
          po_price      = abap_true
          tax_code      = abap_true
          matl_group    = abap_true
          gr_ind        = abap_true
          ir_ind        = abap_true
          acctasscat    = COND #( WHEN ls_new-AccountAssignmentCategory IS NOT INITIAL THEN abap_true ELSE abap_false )
        ) TO lt_itemsx.

        DATA(lv_delivery_date) = COND #(
          WHEN lv_mass_delivery_date IS NOT INITIAL THEN lv_mass_delivery_date
          WHEN ls_new-DeliveryDate IS NOT INITIAL THEN ls_new-DeliveryDate
          ELSE lv_doc_date + 7 ).

        APPEND VALUE #( po_item = ls_new-PoItem sched_line = '0001' delivery_date = lv_delivery_date quantity = ls_new-Quantity ) TO lt_schedule.
        APPEND VALUE #( po_item = ls_new-PoItem sched_line = '0001' po_itemx = abap_true sched_linex = abap_true delivery_date = abap_true quantity = abap_true ) TO lt_schedulex.

        IF ls_new-AccountAssignmentCategory IS NOT INITIAL.
          APPEND VALUE #( po_item = ls_new-PoItem serial_no = '01' po_itemx = abap_true gl_account = abap_true costcenter = abap_true ) TO lt_accountx.
        ENDIF.
      ENDLOOP.


      DATA(lt_all_texts) = mt_text_create.
      APPEND LINES OF mt_text_change TO lt_all_texts.

      LOOP AT lt_all_texts INTO DATA(ls_txt) WHERE PoNumber = lv_po.
        IF ls_txt-TextContent IS INITIAL. CONTINUE. ENDIF.
        lv_text_len = strlen( ls_txt-TextContent ).
        lv_text_off = 0.
        WHILE lv_text_off < lv_text_len.
          lv_chunk = 132.
          IF lv_text_len - lv_text_off < 132. lv_chunk = lv_text_len - lv_text_off. ENDIF.
          APPEND VALUE #(
            po_number = lv_po
            po_item   = ''
            text_id   = ls_txt-TextId
            text_form = '*'
            text_line = ls_txt-TextContent+lv_text_off(lv_chunk)
          ) TO lt_bapi_text.
          lv_text_off = lv_text_off + lv_chunk.
        ENDWHILE.
      ENDLOOP.


      CALL FUNCTION 'BAPI_PO_CHANGE'
        EXPORTING
          purchaseorder = ls_header_bapi-po_number
          poheader      = ls_header_bapi
          poheaderx     = ls_header_bapix
        TABLES
          return        = lt_return
          poitem        = lt_items
          poitemx       = lt_itemsx
          poschedule    = lt_schedule
          poschedulex   = lt_schedulex
          poaccount     = lt_account
          poaccountx    = lt_accountx
          potextheader  = lt_bapi_text.

      APPEND LINES OF lt_return TO et_msg.
    ENDLOOP.
  ENDMETHOD.


  METHOD save_log_db.
    IF mt_log_create IS NOT INITIAL.
      MODIFY zpochange FROM TABLE @mt_log_create.
    ENDIF.
  ENDMETHOD.

  METHOD add_item_delete_buffer.
    APPEND VALUE #( PoNumber = iv_po_number PoItem = iv_po_item ) TO mt_item_delete.

    DATA: lv_ts   TYPE timestampl,
          lv_uuid TYPE sysuuid_x16.

    GET TIME STAMP FIELD lv_ts.

    TRY.
        lv_uuid = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        lv_uuid = '00000000000000000000000000000000'.
    ENDTRY.

    APPEND VALUE #(
      log_id     = lv_uuid
      po_number  = iv_po_number
      po_item    = iv_po_item
      field_name = 'PO_ITEM'
      old_value  = 'ACTIVE'
      new_value  = 'DELETED'
      change_reason = iv_reason
      changed_by = sy-uname
      changed_at = lv_ts
    ) TO mt_log_create.
  ENDMETHOD.

  METHOD add_delete_to_buffer.
    APPEND VALUE #(  real_no = iv_po_number ) TO mt_po_delete.
    DATA: lv_ts   TYPE timestampl,
          lv_uuid TYPE sysuuid_x16.

    GET TIME STAMP FIELD lv_ts.

    TRY.
        lv_uuid = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        CLEAR lv_uuid.
    ENDTRY.
    APPEND VALUE #(
      log_id     = lv_uuid
      po_number  = iv_po_number
      po_item    = '00000'
      field_name = 'PO_HEADER'
      old_value  = 'ACTIVE'
      new_value  = 'DELETED'
      change_reason = iv_reason
      changed_by = sy-uname
      changed_at = lv_ts
    ) TO mt_log_create.

  ENDMETHOD.

  METHOD add_text_to_buffer.

    IF is_text-TextContent IS INITIAL.
      RETURN.
    ENDIF.

    APPEND is_text TO mt_text_create.

    DATA: lv_ts   TYPE timestampl,
          lv_uuid TYPE sysuuid_x16.

    GET TIME STAMP FIELD lv_ts.

    TRY.
        lv_uuid = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        CLEAR lv_uuid.
    ENDTRY.

    APPEND VALUE #(
      log_id        = lv_uuid
      po_number     = is_text-PoNumber
      po_item       = '00000'
      field_name    = 'NOTE'
      old_value     = ''
      new_value     = is_text-TextContent
      change_reason = 'Create Note'
      changed_by    = sy-uname
      changed_at    = lv_ts
    ) TO mt_log_create.

  ENDMETHOD.

  METHOD add_text_change_buffer.
    READ TABLE mt_text_change WITH KEY TextUuid = is_text-TextUuid TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      MODIFY mt_text_change FROM is_text INDEX sy-tabix.
    ELSE.
      APPEND is_text TO mt_text_change.
    ENDIF.
  ENDMETHOD.

  METHOD add_text_delete_buffer.
    APPEND VALUE #( PoNumber = iv_ponumber TextUuid = iv_uuid ) TO mt_text_delete.
  ENDMETHOD.

  METHOD add_attach_to_buffer.

    IF is_attach-Filename IS INITIAL.
      RETURN.
    ENDIF.

    APPEND is_attach TO mt_attach_create.

    DATA: lv_ts   TYPE timestampl,
          lv_uuid TYPE sysuuid_x16.

    GET TIME STAMP FIELD lv_ts.

    TRY.
        lv_uuid = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        CLEAR lv_uuid.
    ENDTRY.

    APPEND VALUE #(
      log_id        = lv_uuid
      po_number     = is_attach-PoNumber
      po_item       = '00000'
      field_name    = 'ATTACHMENT'
      old_value     = ''
      new_value     = is_attach-Filename
      change_reason = 'Uploaded new file'
      changed_by    = sy-uname
      changed_at    = lv_ts
    ) TO mt_log_create.


  ENDMETHOD.

  METHOD add_attach_change_buffer.
    READ TABLE mt_attach_change WITH KEY AttachUuid = is_attach-AttachUuid TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      MODIFY mt_attach_change FROM is_attach INDEX sy-tabix.
    ELSE.
      APPEND is_attach TO mt_attach_change.
    ENDIF.
  ENDMETHOD.

  METHOD add_attach_delete_buffer.
    APPEND VALUE #( PoNumber = iv_ponumber AttachUuid = iv_uuid Filename = iv_filename ) TO mt_attach_delete.
  ENDMETHOD.

      METHOD process_attachments_and_texts.
      DATA: lt_text_db   TYPE TABLE OF zpotext,
            lt_attach_db TYPE TABLE OF zpoattach.

      LOOP AT mt_attach_delete INTO DATA(ls_del_att).
        delete_from_gos( iv_po_number = ls_del_att-PoNumber iv_filename = ls_del_att-Filename ).
        DELETE FROM zpoattach WHERE attach_uuid = @ls_del_att-AttachUuid.
      ENDLOOP.

      LOOP AT mt_text_delete INTO DATA(ls_del_txt).
        DELETE FROM zpotext WHERE text_uuid = @ls_del_txt-TextUuid.
      ENDLOOP.

      LOOP AT mt_attach_create INTO DATA(ls_new_att).
        IF ls_new_att-Filename IS INITIAL. CONTINUE. ENDIF.

        attach_to_gos( iv_po_number = ls_new_att-PoNumber
                       iv_filename  = CONV #( ls_new_att-Filename )
                       iv_mimetype  = CONV #( ls_new_att-MimeType )
                       iv_content   = ls_new_att-Attachment ).

        APPEND VALUE #( attach_uuid           = ls_new_att-AttachUuid
                        ponumber              = ls_new_att-PoNumber
                        filename              = ls_new_att-Filename
                        mime_type             = ls_new_att-MimeType
                        attachment            = ls_new_att-Attachment
                        local_last_changed_at = ls_new_att-LocalLastChangedAt ) TO lt_attach_db.
      ENDLOOP.

      LOOP AT mt_attach_change INTO DATA(ls_upd_att).

        IF ls_upd_att-Filename IS INITIAL.
          SELECT SINGLE filename FROM zpoattach
            WHERE attach_uuid = @ls_upd_att-AttachUuid
            INTO @DATA(lv_old_fn_del).
          IF sy-subrc = 0 AND lv_old_fn_del IS NOT INITIAL.
            delete_from_gos( iv_po_number = ls_upd_att-PoNumber
                             iv_filename  = CONV string( lv_old_fn_del ) ).
          ENDIF.
          DELETE FROM zpoattach WHERE attach_uuid = @ls_upd_att-AttachUuid.
          CONTINUE.
        ENDIF.

        SELECT SINGLE filename FROM zpoattach
          WHERE attach_uuid = @ls_upd_att-AttachUuid
          INTO @DATA(lv_old_filename).

        IF sy-subrc = 0 AND lv_old_filename IS NOT INITIAL.
          delete_from_gos( iv_po_number = ls_upd_att-PoNumber
                           iv_filename  = CONV string( lv_old_filename ) ).
        ENDIF.

        IF ls_upd_att-Attachment IS NOT INITIAL.
          attach_to_gos( iv_po_number = ls_upd_att-PoNumber
                         iv_filename  = CONV string( ls_upd_att-Filename )
                         iv_mimetype  = CONV string( ls_upd_att-MimeType )
                         iv_content   = ls_upd_att-Attachment ).
        ENDIF.

        MODIFY zpoattach FROM @( VALUE #( attach_uuid           = ls_upd_att-AttachUuid
                                          ponumber              = ls_upd_att-PoNumber
                                          filename              = ls_upd_att-Filename
                                          mime_type             = ls_upd_att-MimeType
                                          attachment            = ls_upd_att-Attachment
                                          local_last_changed_at = ls_upd_att-LocalLastChangedAt ) ).
      ENDLOOP.

      IF lt_attach_db IS NOT INITIAL. MODIFY zpoattach FROM TABLE @lt_attach_db. ENDIF.

      LOOP AT mt_text_create INTO DATA(ls_new_txt).
        IF ls_new_txt-TextContent IS INITIAL. CONTINUE. ENDIF.
        APPEND VALUE #( text_uuid    = ls_new_txt-TextUuid
                        ponumber     = ls_new_txt-PoNumber
                        text_id      = ls_new_txt-TextId
                        text_content = ls_new_txt-TextContent ) TO lt_text_db.
      ENDLOOP.
      IF lt_text_db IS NOT INITIAL. MODIFY zpotext FROM TABLE @lt_text_db. ENDIF.

      LOOP AT mt_text_change INTO DATA(ls_upd_txt).
        IF ls_upd_txt-TextContent IS INITIAL.
          DELETE FROM zpotext WHERE text_uuid = @ls_upd_txt-TextUuid.
          CONTINUE.
        ENDIF.
        MODIFY zpotext FROM @( VALUE #( text_uuid    = ls_upd_txt-TextUuid
                                        ponumber     = ls_upd_txt-PoNumber
                                        text_id      = ls_upd_txt-TextId
                                        text_content = ls_upd_txt-TextContent ) ).
      ENDLOOP.

    ENDMETHOD.


  METHOD attach_to_gos.
    DATA: lo_gos_api   TYPE REF TO cl_gos_api,
          ls_bus_obj   TYPE sibflporb,
          ls_gos_item  TYPE gos_s_attcont,
          lv_extension TYPE char10.

    ls_bus_obj-instid = iv_po_number. ls_bus_obj-typeid = 'BUS2012'. ls_bus_obj-catid  = 'BO'.
    SPLIT iv_filename AT '.' INTO TABLE DATA(lt_parts).
    DATA(lv_parts_count) = lines( lt_parts ).
    IF lv_parts_count > 1. READ TABLE lt_parts INDEX lv_parts_count INTO lv_extension. ELSE. lv_extension = 'BIN'. ENDIF.

    ls_gos_item-atta_cat   = cl_gos_api=>c_msg.
    ls_gos_item-content_x  = iv_content.
    ls_gos_item-filesize   = xstrlen( iv_content ).
    ls_gos_item-filename   = iv_filename.
    ls_gos_item-descr      = iv_filename.
    ls_gos_item-tech_type  = to_upper( lv_extension ).
    ls_gos_item-lang       = sy-langu.

    TRY.
        lo_gos_api = cl_gos_api=>create_instance( EXPORTING is_object = ls_bus_obj ).
        lo_gos_api->insert_al_item( EXPORTING is_attcont = ls_gos_item iv_roltype = cl_gos_api=>c_attachment ).
      CATCH cx_gos_api.
    ENDTRY.
  ENDMETHOD.

  METHOD delete_from_gos.
    DATA: lo_gos_api TYPE REF TO cl_gos_api, ls_object TYPE sibflporb, lt_links TYPE obl_t_link,
          ls_att_key TYPE gos_s_attkey.
    ls_object-typeid = 'BUS2012'. ls_object-catid = 'BO'. ls_object-instid = iv_po_number.

    TRY.
        cl_binary_relation=>read_links( EXPORTING is_object = ls_object ip_logsys = space
                                        IMPORTING et_links = lt_links ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

    LOOP AT lt_links INTO DATA(ls_link) WHERE typeid_b = 'MESSAGE'.
      DATA(lv_objtp) = ls_link-instid_b+17(3). DATA(lv_objyr) = ls_link-instid_b+20(2).
      DATA(lv_objno) = ls_link-instid_b+22(12).
      SELECT SINGLE objdes FROM sood WHERE objtp = @lv_objtp AND objyr = @lv_objyr
                                                             AND objno = @lv_objno INTO @DATA(lv_sood_descr).
      IF sy-subrc = 0 AND lv_sood_descr = iv_filename.
        TRY.
            IF lo_gos_api IS INITIAL. lo_gos_api = cl_gos_api=>create_instance( is_object = ls_object ). ENDIF.
            ls_att_key-atta_id = ls_link-instid_b. ls_att_key-atta_cat = ls_link-catid_b.
            lo_gos_api->delete_al_item( is_atta_key = ls_att_key ).
            EXIT.
          CATCH cx_gos_api.
        ENDTRY.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.


CLASS lhc_attachment DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS update FOR MODIFY IMPORTING entities FOR UPDATE Attachment.
    METHODS delete FOR MODIFY IMPORTING keys FOR DELETE Attachment.

    METHODS rba_poheader FOR READ
      IMPORTING keys_rba FOR READ Attachment\_Poheader FULL result_requested RESULT result LINK association_links.
    METHODS requestdeleteattachment FOR MODIFY
      IMPORTING keys FOR ACTION Attachment~requestdeleteattachment.
ENDCLASS.

CLASS lhc_attachment IMPLEMENTATION.
  METHOD update.
    DATA: lv_ts   TYPE timestampl,
          lv_uuid TYPE sysuuid_x16.
    GET TIME STAMP FIELD lv_ts.

    LOOP AT entities ASSIGNING FIELD-SYMBOL(<fs_ent>).
      SELECT SINGLE * FROM ZI_PurchaseOrderAttachTP
        WHERE AttachUuid = @<fs_ent>-AttachUuid
        INTO @DATA(ls_db).

      IF sy-subrc = 0.
        DATA(lv_old_filename) = ls_db-Filename.
        DATA(lv_is_changed)   = abap_false.

        IF <fs_ent>-%control-Filename = if_abap_behv=>mk-on.

          DATA(lv_is_valid_format) = abap_false.
          DATA(lv_ext) = VALUE string( ).

          SPLIT <fs_ent>-Filename AT '.' INTO TABLE DATA(lt_parts).
          DATA(lv_cnt) = lines( lt_parts ).

          IF lv_cnt > 1.
            READ TABLE lt_parts INDEX lv_cnt INTO lv_ext.
            CASE to_upper( lv_ext ).
              WHEN 'PDF' OR 'JPG' OR 'JPEG' OR 'PNG' OR 'TXT' OR 'XLS' OR 'XLSX' OR 'DOC' OR 'DOCX'.
                lv_is_valid_format = abap_true.
            ENDCASE.
          ENDIF.

          IF lv_is_valid_format = abap_false.
            APPEND VALUE #( %tky = <fs_ent>-%tky ) TO failed-attachment.
            APPEND VALUE #(
              %tky = <fs_ent>-%tky
              %msg = new_message_with_text(
                       severity = if_abap_behv_message=>severity-error
                       text     = |Invalid '.{ lv_ext }'. Use PDF,JPG,PNG,DOC,XLS,TXT| )
            ) TO reported-attachment.

            CONTINUE.
          ENDIF.

          ls_db-Filename = <fs_ent>-Filename.
          lv_is_changed = abap_true.

          CASE to_upper( lv_ext ).
            WHEN 'PDF'.  ls_db-MimeType = 'application/pdf'.
            WHEN 'JPG' OR 'JPEG'. ls_db-MimeType = 'image/jpeg'.
            WHEN 'PNG'.  ls_db-MimeType = 'image/png'.
            WHEN 'TXT'.  ls_db-MimeType = 'text/plain'.
            WHEN 'XLS'.  ls_db-MimeType = 'application/vnd.ms-excel'.
            WHEN 'XLSX'. ls_db-MimeType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'.
            WHEN 'DOC'.  ls_db-MimeType = 'application/msword'.
            WHEN 'DOCX'. ls_db-MimeType = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'.
          ENDCASE.

        ENDIF.

        IF <fs_ent>-%control-Attachment = if_abap_behv=>mk-on.
          ls_db-Attachment = <fs_ent>-Attachment.
          lv_is_changed = abap_true.
        ENDIF.
        IF <fs_ent>-%control-MimeType = if_abap_behv=>mk-on.
          ls_db-MimeType = <fs_ent>-MimeType.
        ENDIF.

        IF lv_is_changed = abap_true AND ls_db-Filename IS NOT INITIAL.
          IF lv_old_filename <> ls_db-Filename OR lv_old_filename IS NOT INITIAL.
            TRY. lv_uuid = cl_system_uuid=>create_uuid_x16_static( ). CATCH cx_uuid_error. ENDTRY.

            DATA(lv_new_filename) = ls_db-Filename.
            IF lv_old_filename = lv_new_filename.
              lv_new_filename = |{ lv_new_filename } (Content Updated)|.
            ENDIF.

            APPEND VALUE #(
              log_id        = lv_uuid
              po_number     = ls_db-PoNumber
              po_item       = '00000'
              field_name    = 'ATTACHMENT'
              old_value     = lv_old_filename
              new_value     = lv_new_filename
              change_reason = 'Changed Attachment'
              changed_by    = sy-uname
              changed_at    = lv_ts
            ) TO zcl_t_buffer=>mt_log_create.
          ENDIF.
        ENDIF.

        zcl_t_buffer=>add_attach_change_buffer( ls_db ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD delete.

  ENDMETHOD.

  METHOD rba_poheader.
  ENDMETHOD.
  METHOD requestDeleteAttachment.
    DATA: lv_ts TYPE timestampl.
    DATA: lt_log_create TYPE TABLE FOR CREATE ZI_PurchaseOrderTP\_PoChangeLog.
    GET TIME STAMP FIELD lv_ts.

    LOOP AT keys INTO DATA(ls_key).

      IF ls_key-%is_draft = abap_true.


      ELSE.
        SELECT SINGLE Filename, PoNumber
          FROM ZI_PurchaseOrderAttachTP
          WHERE AttachUuid = @ls_key-AttachUuid
          INTO @DATA(ls_attach).

        IF sy-subrc = 0 AND ls_key-%param-Reason IS NOT INITIAL.

          zcl_t_buffer=>add_attach_delete_buffer(
            iv_ponumber = ls_attach-PoNumber
            iv_uuid     = ls_key-AttachUuid
            iv_filename = CONV string( ls_attach-Filename )
          ).

          TRY.
              DATA(lv_uuid) = cl_system_uuid=>create_uuid_x16_static( ).

              APPEND VALUE #(
                log_id        = lv_uuid
                po_number     = ls_attach-PoNumber
                po_item       = '00000'
                field_name    = 'ATTACHMENT'
                old_value     = CONV string( ls_attach-Filename )
                new_value     = 'DELETED'
                change_reason = ls_key-%param-Reason
                changed_by    = sy-uname
                changed_at    = lv_ts
              ) TO zcl_t_buffer=>mt_log_create.

              APPEND VALUE #(
                %tky-%is_draft = ls_key-%is_draft
                PoNumber       = ls_attach-PoNumber
                %target = VALUE #( (
                  %is_draft    = ls_key-%is_draft
                  %cid         = lv_uuid
                  LogID        = lv_uuid
                  PoItem       = '00000'
                  FieldName    = 'ATTACHMENT'
                  OldValue     = CONV string( ls_attach-Filename )
                  NewValue     = 'DELETED'
                  ChangeReason = ls_key-%param-Reason
                  ChangedBy    = sy-uname
                  ChangedAt    = lv_ts
                  %control     = VALUE #(
                    LogID        = if_abap_behv=>mk-on
                    PoItem       = if_abap_behv=>mk-on
                    FieldName    = if_abap_behv=>mk-on
                    OldValue     = if_abap_behv=>mk-on
                    NewValue     = if_abap_behv=>mk-on
                    ChangeReason = if_abap_behv=>mk-on
                    ChangedBy    = if_abap_behv=>mk-on
                    ChangedAt    = if_abap_behv=>mk-on )
                ) )
              ) TO lt_log_create.

            CATCH cx_uuid_error.
          ENDTRY.

        ENDIF.
      ENDIF.

    ENDLOOP.

    IF keys IS NOT INITIAL.
      MODIFY ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
        ENTITY Attachment
        DELETE FROM VALUE #( FOR k IN keys ( %tky = k-%tky ) ).
    ENDIF.

    IF lt_log_create IS NOT INITIAL.
      MODIFY ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
        ENTITY Header
        CREATE BY \_PoChangeLog FROM lt_log_create.
    ENDIF.

  ENDMETHOD.


ENDCLASS.

CLASS lhc_potext DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS update FOR MODIFY IMPORTING entities FOR UPDATE PoText.
    METHODS delete FOR MODIFY IMPORTING keys FOR DELETE PoText.

    METHODS rba_poheader FOR READ
      IMPORTING keys_rba FOR READ PoText\_Poheader FULL result_requested RESULT result LINK association_links.
    METHODS requestdeletenote FOR MODIFY
      IMPORTING keys FOR ACTION Potext~requestdeletenote.
ENDCLASS.

CLASS lhc_potext IMPLEMENTATION.
  METHOD update.
    DATA: lv_ts   TYPE timestampl,
          lv_uuid TYPE sysuuid_x16.
    GET TIME STAMP FIELD lv_ts.

    LOOP AT entities ASSIGNING FIELD-SYMBOL(<fs_ent>).
      SELECT SINGLE * FROM ZI_PurchaseOrderTextTP
        WHERE TextUuid = @<fs_ent>-TextUuid
        INTO @DATA(ls_db).

      IF sy-subrc = 0.
        DATA(lv_old_text) = ls_db-TextContent.

        IF <fs_ent>-%control-TextContent = if_abap_behv=>mk-on.
          ls_db-TextContent = <fs_ent>-TextContent.
        ENDIF.

        IF lv_old_text <> ls_db-TextContent AND ls_db-TextContent IS NOT INITIAL.
          TRY. lv_uuid = cl_system_uuid=>create_uuid_x16_static( ). CATCH cx_uuid_error. ENDTRY.
          APPEND VALUE #(
            log_id        = lv_uuid
            po_number     = ls_db-PoNumber
            po_item       = '00000'
            field_name    = 'NOTE'
            old_value     = lv_old_text
            new_value     = ls_db-TextContent
            change_reason = 'Changed Note'
            changed_by    = sy-uname
            changed_at    = lv_ts
          ) TO zcl_t_buffer=>mt_log_create.
        ENDIF.

        zcl_t_buffer=>add_text_change_buffer( ls_db ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD delete.
  ENDMETHOD.

  METHOD rba_poheader.
  ENDMETHOD.
  METHOD requestDeleteNote.
    DATA: lv_ts TYPE timestampl.
    DATA: lt_log_create TYPE TABLE FOR CREATE ZI_PurchaseOrderTP\_PoChangeLog.
    GET TIME STAMP FIELD lv_ts.

    LOOP AT keys INTO DATA(ls_key).

      IF ls_key-%is_draft = abap_true.

      ELSE.
        SELECT SINGLE TextContent, PoNumber
          FROM ZI_PurchaseOrderTextTP
          WHERE TextUuid = @ls_key-TextUuid
          INTO @DATA(ls_text).

        IF sy-subrc = 0 AND ls_key-%param-Reason IS NOT INITIAL.

          zcl_t_buffer=>add_text_delete_buffer(
            iv_ponumber = ls_text-PoNumber
            iv_uuid     = ls_key-TextUuid
          ).

          TRY.
              DATA(lv_uuid) = cl_system_uuid=>create_uuid_x16_static( ).

              APPEND VALUE #(
                log_id        = lv_uuid
                po_number     = ls_text-PoNumber
                po_item       = '00000'
                field_name    = 'NOTE'
                old_value     = CONV string( ls_text-TextContent )
                new_value     = 'DELETED'
                change_reason = ls_key-%param-Reason
                changed_by    = sy-uname
                changed_at    = lv_ts
              ) TO zcl_t_buffer=>mt_log_create.

              APPEND VALUE #(
                %tky-%is_draft = ls_key-%is_draft
                PoNumber       = ls_text-PoNumber
                %target = VALUE #( (
                  %is_draft    = ls_key-%is_draft
                  %cid         = lv_uuid
                  LogID        = lv_uuid
                  PoItem       = '00000'
                  FieldName    = 'NOTE'
                  OldValue     = CONV string( ls_text-TextContent )
                  NewValue     = 'DELETED'
                  ChangeReason = ls_key-%param-Reason
                  ChangedBy    = sy-uname
                  ChangedAt    = lv_ts
                  %control     = VALUE #(
                    LogID        = if_abap_behv=>mk-on
                    PoItem       = if_abap_behv=>mk-on
                    FieldName    = if_abap_behv=>mk-on
                    OldValue     = if_abap_behv=>mk-on
                    NewValue     = if_abap_behv=>mk-on
                    ChangeReason = if_abap_behv=>mk-on
                    ChangedBy    = if_abap_behv=>mk-on
                    ChangedAt    = if_abap_behv=>mk-on )
                ) )
              ) TO lt_log_create.

            CATCH cx_uuid_error.
          ENDTRY.

        ENDIF.
      ENDIF.

    ENDLOOP.

    IF keys IS NOT INITIAL.
      MODIFY ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
        ENTITY PoText
        DELETE FROM VALUE #( FOR k IN keys ( %tky = k-%tky ) ).
    ENDIF.

    IF lt_log_create IS NOT INITIAL.
      MODIFY ENTITIES OF ZI_PurchaseOrderTP IN LOCAL MODE
        ENTITY Header
        CREATE BY \_PoChangeLog FROM lt_log_create.
    ENDIF.

  ENDMETHOD.


ENDCLASS.
