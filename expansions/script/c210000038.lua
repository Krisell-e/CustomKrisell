-- Last Breath
-- ID: 210000038
local s,id=GetID()
local CARD_REXXO = 210000020

function s.initial_effect(c)
    -- ============================================
    -- Efecto 1: Enviar todos los monstruos propios al GY,
    -- si al menos 1 WIND fue enviado, SS Synchro WIND del Extra Deck
    -- ============================================
    local e1 = Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id, 0))
    e1:SetCategory(CATEGORY_TOGRAVE + CATEGORY_SPECIAL_SUMMON)
    e1:SetType(EFFECT_TYPE_ACTIVATE)
    e1:SetCode(EVENT_FREE_CHAIN)
    e1:SetTarget(s.target1)
    e1:SetOperation(s.activate1)
    c:RegisterEffect(e1)

    -- ============================================
    -- Efecto 2: Si un Synchro WIND que controlas deja el campo,
    -- desterrar esta carta del GY para SS Rexxo
    -- ============================================
    local e2 = Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id, 1))
    e2:SetCategory(CATEGORY_SPECIAL_SUMMON)
    e2:SetType(EFFECT_TYPE_FIELD + EFFECT_TYPE_TRIGGER_O)
    e2:SetCode(EVENT_LEAVE_FIELD)
    e2:SetProperty(EFFECT_FLAG_DELAY)
    e2:SetRange(LOCATION_GRAVE)
    e2:SetCountLimit(1)
    e2:SetCondition(s.con2)
    e2:SetCost(aux.bfgcost)
    e2:SetTarget(s.target2)
    e2:SetOperation(s.activate2)
    c:RegisterEffect(e2)
end

-- ============================================
-- EFECTO 1
-- ============================================

-- Filtro para el Synchro WIND del Extra Deck
function s.spfilter1(c, e, tp)
    return c:IsType(TYPE_SYNCHRO)
        and c:IsAttribute(ATTRIBUTE_WIND)
        and c:IsCanBeSpecialSummoned(e, 0, tp, true, true)
end

function s.target1(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then
        local g = Duel.GetMatchingGroup(Card.IsMonster, tp, LOCATION_MZONE, 0, nil)
        if #g == 0 then return false end
        -- Al menos 1 monstruo WIND en el campo
        if not g:IsExists(Card.IsAttribute, 1, nil, ATTRIBUTE_WIND) then return false end
        -- Al menos 1 Synchro WIND en el Extra Deck
        return Duel.IsExistingMatchingCard(s.spfilter1, tp, LOCATION_EXTRA, 0, 1, nil, e, tp)
    end
    local g = Duel.GetMatchingGroup(Card.IsMonster, tp, LOCATION_MZONE, 0, nil)
    Duel.SetOperationInfo(0, CATEGORY_TOGRAVE, g, #g, tp, LOCATION_MZONE)
    Duel.SetOperationInfo(0, CATEGORY_SPECIAL_SUMMON, nil, 1, tp, LOCATION_EXTRA)
end

function s.activate1(e, tp, eg, ep, ev, re, r, rp)
    local c = e:GetHandler()
    local g = Duel.GetMatchingGroup(Card.IsMonster, tp, LOCATION_MZONE, 0, nil)
    if #g == 0 then return end

    -- Enviar todos los monstruos propios al GY
    Duel.SendtoGrave(g, REASON_EFFECT)

    -- Comprobar cuáles fueron realmente enviados al GY
    local sg = Duel.GetOperatedGroup()
    if not sg:IsExists(function(tc)
        return tc:IsAttribute(ATTRIBUTE_WIND) and tc:IsLocation(LOCATION_GRAVE)
    end, 1, nil) then
        return
    end

    -- Invocación Especial del Synchro WIND del Extra Deck
    if Duel.GetLocationCountFromEx(tp) <= 0 then return end
    Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_SPSUMMON)
    local sp = Duel.SelectMatchingCard(tp, s.spfilter1, tp, LOCATION_EXTRA, 0, 1, 1, nil, e, tp)
    local sc = sp:GetFirst()
    if not sc then return end

    if Duel.SpecialSummon(sc, 0, tp, tp, true, true, POS_FACEUP) == 0 then return end

    -- Registrar el retorno al Extra Deck durante la End Phase
    local e_ret = Effect.CreateEffect(c)
    e_ret:SetType(EFFECT_TYPE_FIELD + EFFECT_TYPE_CONTINUOUS)
    e_ret:SetCode(EVENT_PHASE + PHASE_END)
    e_ret:SetRange(LOCATION_MZONE)
    e_ret:SetCountLimit(1)
    e_ret:SetOperation(s.retop)
    e_ret:SetReset(RESET_EVENT + RESETS_STANDARD + RESET_PHASE + PHASE_END)
    sc:RegisterEffect(e_ret)

    -- Aplicar el bloqueo: no puedes Invocar Especialmente por el resto del turno
        -- Aplicar el bloqueo: no puedes Invocar Especialmente por el resto del turno
    -- EFFECT_FLAG_CLIENT_HINT + SetDescription hacen que se muestre el aviso
    -- al pasar el cursor sobre el nombre del jugador afectado
    local e_lock = Effect.CreateEffect(c)
    e_lock:SetType(EFFECT_TYPE_FIELD)
    e_lock:SetCode(EFFECT_CANNOT_SPECIAL_SUMMON)
    e_lock:SetProperty(EFFECT_FLAG_PLAYER_TARGET + EFFECT_FLAG_CLIENT_HINT)
    e_lock:SetDescription(aux.Stringid(id, 2))  -- Índice del string de aviso
    e_lock:SetTargetRange(1, 0)
    e_lock:SetReset(RESET_PHASE + PHASE_END)
    Duel.RegisterEffect(e_lock, tp)
end

-- Retorno al Extra Deck durante la End Phase
function s.retop(e, tp, eg, ep, ev, re, r, rp)
    local c = e:GetHandler()
    Duel.SendtoDeck(c, nil, SEQ_DECKTOP, REASON_EFFECT)
end

-- ============================================
-- EFECTO 2
-- ============================================

-- Condición: un Synchro WIND que controlabas dejó el campo
function s.con2(e, tp, eg, ep, ev, re, r, rp)
    return eg:IsExists(function(c)
        return c:IsPreviousControler(tp)
            and c:IsPreviousLocation(LOCATION_MZONE)
            and c:IsType(TYPE_SYNCHRO)
            and c:IsAttribute(ATTRIBUTE_WIND)
    end, 1, nil)
end

-- Filtro para Rexxo (mano, Deck o GY)
function s.thfilter2(c, e, tp)
    return c:IsCode(CARD_REXXO) and c:IsCanBeSpecialSummoned(e, 0, tp, false, false)
end

function s.target2(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then
        return Duel.GetLocationCount(tp, LOCATION_MZONE) > 0
            and Duel.IsExistingMatchingCard(s.thfilter2, tp,
                LOCATION_HAND + LOCATION_DECK + LOCATION_GRAVE, 0, 1, nil, e, tp)
    end
    Duel.SetOperationInfo(0, CATEGORY_SPECIAL_SUMMON, nil, 1, tp,
        LOCATION_HAND + LOCATION_DECK + LOCATION_GRAVE)
end

function s.activate2(e, tp, eg, ep, ev, re, r, rp)
    if Duel.GetLocationCount(tp, LOCATION_MZONE) <= 0 then return end
    Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_SPSUMMON)
    local g = Duel.SelectMatchingCard(tp, s.thfilter2, tp,
        LOCATION_HAND + LOCATION_DECK + LOCATION_GRAVE, 0, 1, 1, nil, e, tp)
    local tc = g:GetFirst()
    if tc then
        Duel.SpecialSummon(tc, 0, tp, tp, false, false, POS_FACEUP)
    end
end