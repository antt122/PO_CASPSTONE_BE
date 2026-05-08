*&---------------------------------------------------------------------*
*& Report ZPG_VENDOR_EVAL
*&---------------------------------------------------------------------*
REPORT ZPG_VENDOR_EVAL.

*----------------------------------------------------------------------*
* TABLES AND DATA DEFINITIONS
*----------------------------------------------------------------------*
TABLES: ekko, lfa1, ztb_vend_evalt.

TYPES: BEGIN OF ty_vendor,
         supplier TYPE lifnr,
       END OF ty_vendor.

DATA: gt_vendors    TYPE TABLE OF ty_vendor,
      gs_eval_res   TYPE ztb_vend_evalt,
      gt_eval_res   TYPE TABLE OF ztb_vend_evalt.

DATA: gv_first_date TYPE datum,
      gv_last_date  TYPE datum.

*----------------------------------------------------------------------*
* SELECTION SCREEN
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_monat TYPE monat OBLIGATORY DEFAULT sy-datum+4(2),
              p_gjahr TYPE gjahr OBLIGATORY DEFAULT sy-datum(4).
  PARAMETERS: p_test  AS CHECKBOX DEFAULT 'X'. " Test mode
SELECTION-SCREEN END OF BLOCK b1.

*----------------------------------------------------------------------*
* MAIN PROCESSING
*----------------------------------------------------------------------*
START-OF-SELECTION.
  DATA: lv_poper TYPE poper.
  lv_poper = p_monat.


  CALL FUNCTION 'FIRST_DAY_IN_PERIOD_GET'
    EXPORTING
      i_gjahr = p_gjahr
      i_periv = 'K4'
      i_poper = lv_poper
    IMPORTING
      e_date  = gv_first_date.

  CALL FUNCTION 'LAST_DAY_IN_PERIOD_GET'
    EXPORTING
      i_gjahr = p_gjahr
      i_periv = 'K4'
      i_poper = lv_poper
    IMPORTING
      e_date  = gv_last_date.

  MESSAGE i002(ZVE) WITH p_monat p_gjahr.
  MESSAGE i003(ZVE) WITH gv_first_date gv_last_date.
  ULINE.

  SELECT DISTINCT lifnr
    FROM ztb_vendor_map
    INTO TABLE @gt_vendors
    WHERE lifnr IS NOT NULL.

  IF gt_vendors IS INITIAL.
    MESSAGE e001(ZVE).
    EXIT.
  ENDIF.

  LOOP AT gt_vendors INTO DATA(ls_vend).
    CLEAR: gs_eval_res.

    gs_eval_res-lifnr = ls_vend-supplier.
    gs_eval_res-gjahr = p_gjahr.
    gs_eval_res-monat = p_monat.

    MESSAGE s004(ZVE) WITH ls_vend-supplier.


    PERFORM calc_c1_production USING ls_vend-supplier CHANGING gs_eval_res-score_1.

    PERFORM calc_c2_diversity USING ls_vend-supplier CHANGING gs_eval_res-score_2.

    PERFORM calc_c3_5_recency_curr USING ls_vend-supplier CHANGING gs_eval_res-score_3 gs_eval_res-score_5.


    PERFORM calc_c4_integrity USING ls_vend-supplier CHANGING gs_eval_res-score_4.

    PERFORM calc_c6_status USING ls_vend-supplier CHANGING gs_eval_res-score_6.

    gs_eval_res-total_score = ( gs_eval_res-score_1 + gs_eval_res-score_2 +
                                gs_eval_res-score_3 + gs_eval_res-score_4 +
                                gs_eval_res-score_5 + gs_eval_res-score_6 ) / 6.

    gs_eval_res-erdat = sy-datum.
    gs_eval_res-erzet = sy-uzeit.
    gs_eval_res-ernam = sy-uname.
    GET TIME STAMP FIELD gs_eval_res-timestamp.

    APPEND gs_eval_res TO gt_eval_res.
  ENDLOOP.

  IF gt_eval_res IS NOT INITIAL.
    IF p_test = 'X'.
      MESSAGE i005(ZVE).
      LOOP AT gt_eval_res INTO gs_eval_res.
        WRITE: / gs_eval_res-lifnr,
                 '| S1:', gs_eval_res-score_1,
                 '| S2:', gs_eval_res-score_2,
                 '| S3:', gs_eval_res-score_3,
                 '| S4:', gs_eval_res-score_4,
                 '| S5:', gs_eval_res-score_5,
                 '| S6:', gs_eval_res-score_6,
                 '| TOTAL:', gs_eval_res-total_score.
      ENDLOOP.
    ELSE.
      DELETE FROM ztb_vend_evalt WHERE gjahr = p_gjahr AND monat = p_monat.
      INSERT ztb_vend_evalt FROM TABLE @gt_eval_res.
      IF sy-subrc = 0.
        COMMIT WORK.
        MESSAGE s006(ZVE).
      ELSE.
        ROLLBACK WORK.
        MESSAGE e007(ZVE).
      ENDIF.
    ENDIF.
  ENDIF.


*&---------------------------------------------------------------------*
*& Form CALC_C1_PRODUCTION
*&---------------------------------------------------------------------*
FORM calc_c1_production USING p_lifnr TYPE lifnr CHANGING p_score.
  DATA: lv_count TYPE i,
        lv_start TYPE datum,
        lv_end   TYPE datum.

  CONCATENATE p_gjahr '0101' INTO lv_start.
  CONCATENATE p_gjahr '1231' INTO lv_end.

  SELECT COUNT( ebeln )
    FROM ekko
    WHERE lifnr = @p_lifnr
      AND aedat BETWEEN @lv_start AND @lv_end
    INTO @lv_count.

  IF lv_count > 50.
    p_score = 5.
  ELSEIF lv_count >= 41.
    p_score = 4.
  ELSEIF lv_count >= 31.
    p_score = 3.
  ELSEIF lv_count >= 21.
    p_score = 2.
  ELSE.
    p_score = 1.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form CALC_C2_DIVERSITY
*&---------------------------------------------------------------------*
FORM calc_c2_diversity USING p_lifnr TYPE lifnr CHANGING p_score.
  DATA: lv_count TYPE i,
        lv_start TYPE datum,
        lv_end   TYPE datum.

  CONCATENATE p_gjahr '0101' INTO lv_start.
  CONCATENATE p_gjahr '1231' INTO lv_end.

  SELECT COUNT( DISTINCT bsart ) INTO @lv_count
    FROM ekko
    WHERE lifnr = @p_lifnr
      AND aedat BETWEEN @lv_start AND @lv_end.

  IF lv_count >= 5.
    p_score = 5.
  ELSEIF lv_count = 4.
    p_score = 4.
  ELSEIF lv_count = 3.
    p_score = 3.
  ELSEIF lv_count = 2.
    p_score = 2.
  ELSEIF lv_count = 1.
    p_score = 1.
  ELSE.
    p_score = 0.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form CALC_C3_5_RECENCY_CURR
*&---------------------------------------------------------------------*
FORM calc_c3_5_recency_curr USING p_lifnr TYPE lifnr CHANGING p_score_3 p_score_5.
  DATA: ls_ekko TYPE ekko,
        lv_diff TYPE i.

  SELECT aedat, waers
    FROM ekko
    WHERE lifnr = @p_lifnr
    ORDER BY aedat DESCENDING
    INTO (@ls_ekko-aedat, @ls_ekko-waers)
    UP TO 1 ROWS.
  ENDSELECT.

  IF sy-subrc = 0.

    lv_diff = gv_last_date - ls_ekko-aedat.

    IF lv_diff <= 7.
      p_score_3 = 5.
    ELSEIF lv_diff <= 14.
      p_score_3 = 4.
    ELSEIF lv_diff <= 30.
      p_score_3 = 3.
    ELSEIF lv_diff <= 60.
      p_score_3 = 2.
    ELSE. " > 60
      p_score_3 = 1.
    ENDIF.

    IF ls_ekko-waers = 'VND'.
      p_score_5 = 5.
    ELSEIF ls_ekko-waers = 'USD' OR ls_ekko-waers = 'EUR'.
      p_score_5 = 3.
    ELSE.
      p_score_5 = 1.
    ENDIF.
  ELSE.

    p_score_3 = 0.
    p_score_5 = 0.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form CALC_C4_INTEGRITY
*&---------------------------------------------------------------------*
FORM calc_c4_integrity USING p_lifnr TYPE lifnr CHANGING p_score.
  DATA: ls_lfa1  TYPE lfa1,
        lv_count TYPE i VALUE 0.

  SELECT SINGLE name1, pstlz, adrnr
    FROM lfa1
    INTO (@ls_lfa1-name1, @ls_lfa1-pstlz, @ls_lfa1-adrnr)
    WHERE lifnr = @p_lifnr.

  IF sy-subrc = 0.

    IF ls_lfa1-name1 IS NOT INITIAL. lv_count = lv_count + 1. ENDIF.
    IF ls_lfa1-pstlz IS NOT INITIAL. lv_count = lv_count + 1. ENDIF.
    IF ls_lfa1-adrnr IS NOT INITIAL. lv_count = lv_count + 1. ENDIF.

    IF lv_count = 3.
      p_score = 5.
    ELSEIF lv_count = 2.
      p_score = 3.
    ELSEIF lv_count = 1.
      p_score = 1.
    ELSE.
      p_score = 0.
    ENDIF.
  ELSE.
    p_score = 0.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form CALC_C6_STATUS
*&---------------------------------------------------------------------*
FORM calc_c6_status USING p_lifnr TYPE lifnr CHANGING p_score.
  DATA: ls_lfa1 TYPE lfa1.

  SELECT SINGLE sperr, sperm
    FROM lfa1
    INTO (@ls_lfa1-sperr, @ls_lfa1-sperm)
    WHERE lifnr = @p_lifnr.

  IF sy-subrc = 0.
    IF ls_lfa1-sperr = 'X' AND ls_lfa1-sperm = 'X'.
      p_score = 0.
    ELSEIF ls_lfa1-sperr = 'X' OR ls_lfa1-sperm = 'X'.
      p_score = 2.
    ELSE.
      p_score = 5.
    ENDIF.
  ELSE.
    p_score = 0.
  ENDIF.
ENDFORM.
