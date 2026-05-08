FORM redirect_to_guideline.
  DATA: lv_link TYPE string.

  lv_link = 'https://tinyurl.com/3f3f27tk'.

  CALL METHOD cl_gui_frontend_services=>execute
    EXPORTING
      document = lv_link
    EXCEPTIONS
      OTHERS   = 1.
  IF sy-subrc <> 0.
    RETURN.
  ENDIF.
  CLEAR lv_link.
ENDFORM.

FORM download_template_ult.

  DATA: lr_context TYPE REF TO data,
        lv_rawdata TYPE xstring,
        lv_ext     TYPE string.

  CALL FUNCTION 'ZXLWB_CALLFORM'
    EXPORTING
      iv_formname           = 'ZMMF15400' ##NO_TEXT
      iv_context_ref        = lr_context
      iv_viewer_suppress    = 'X'  " an man hinh xem truoc
    IMPORTING
      ev_document_rawdata   = lv_rawdata
      ev_document_extension = lv_ext
    EXCEPTIONS
      process_terminated    = 1
      OTHERS                = 2.
  IF sy-subrc <> 0 OR lv_rawdata IS INITIAL.
    MESSAGE e003(zmmc15400).
    RETURN.
  ENDIF.

  DATA: lv_action   TYPE i,
        lv_fullpath TYPE string,
        lv_filename TYPE string,
        lv_path     TYPE string.
  CALL METHOD cl_gui_frontend_services=>file_save_dialog
    EXPORTING
      window_title      = 'Save Template As'
      default_extension = 'xlsx'
      default_file_name = |{ gc_tcode }-Template-sample.xlsx|
      file_filter       = 'Excel Files (*.xlsx)|*.xlsx'
    CHANGING
      filename          = lv_filename
      path              = lv_path
      fullpath          = lv_fullpath
      user_action       = lv_action
    EXCEPTIONS
      OTHERS            = 1.
  IF sy-subrc = 0 AND lv_action = cl_gui_frontend_services=>action_ok.

    DATA: lt_binary_data TYPE TABLE OF x255,
          lv_file_length TYPE i.
    CALL FUNCTION 'SCMS_XSTRING_TO_BINARY'
      EXPORTING
        buffer        = lv_rawdata
      IMPORTING
        output_length = lv_file_length
      TABLES
        binary_tab    = lt_binary_data.

    CALL METHOD cl_gui_frontend_services=>gui_download
      EXPORTING
        bin_filesize = lv_file_length
        filename     = lv_fullpath
        filetype     = 'BIN'
      CHANGING
        data_tab     = lt_binary_data
      EXCEPTIONS
        OTHERS       = 1.
    IF sy-subrc = 0.
      MESSAGE s004(zmmc15400).
    ELSE.
      MESSAGE e005(zmmc15400).
    ENDIF.
  ENDIF.
ENDFORM.
