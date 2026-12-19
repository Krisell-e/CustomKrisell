-- Goresacred Truth
-- ID: 210000035
local s,id=GetID()
local SET_GORESACRED = 0xDAF4
local CARD_GORESACRED_TOUCH = 210000033

function s.initial_effect(c)
    -- Activar: Selecciona 1 monstruo del oponente, equipa Goresacred Touch del Deck
    -- y opcionalmente Invoca Especialmente un Synchro Goresacred del Extra Deck
    local e1 = Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id, 0))
    e1:SetCategory(CATEGORY_EQUIP + CATEGORY_SPECIAL_SUMMON)
    e1:SetType(EFFECT_TYPE_ACTIVATE)
    e1:SetCode(EVENT_FREE_CHAIN)
    e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
    e1:SetCountLimit(1, id) -- Hard once per turn
    e1:SetTarget(s.target)
    e1:SetOperation(s.activate)
    c:RegisterEffect(e1)
end

-- ============================================
-- Filtros
-- ============================================

-- Filtro para Goresacred Touch en el Deck
function s.eqfilter(c)
    return c:IsCode(CARD_GORESACRED_TOUCH)
        and c:IsAbleToChangeControler()
        and not c:IsForbidden()
end

-- Filtro para el objetivo: monstruo boca arriba del oponente
function s.tgfilter(c)
    return c:IsFaceup() and c:IsMonster()
end

-- Filtro para Synchro "Goresacred" en el Extra Deck
function s.syfilter(c, e, tp)
    return c:IsType(TYPE_SYNCHRO)
        and c:IsSetCard(SET_GORESACRED)
        and c:IsCanBeSpecialSummoned(e, 0, tp, true, true)
end

-- Comprobar que todos los monstruos que controlas son DARK o WIND
function s.allwinddark(tp)
    local g = Duel.GetMatchingGroup(nil, tp, LOCATION_MZONE, 0, nil)
    if #g == 0 then return true end
    return g:FilterCount(aux.FaceupFilter(function(c)
        return c:IsAttribute(ATTRIBUTE_DARK) or c:IsAttribute(ATTRIBUTE_WIND)
    end), nil) == #g
end

-- ============================================
-- TARGET
-- ============================================
function s.target(e, tp, eg, ep, ev, re, r, rp, chk, chkc)
    if chkc then
        return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(1 - tp) and s.tgfilter(chkc)
    end
    if chk == 0 then
        return Duel.IsExistingTarget(s.tgfilter, tp, 0, LOCATION_MZONE, 1, nil)
            and Duel.IsExistingMatchingCard(s.eqfilter, tp, LOCATION_DECK, 0, 1, nil)
            and Duel.GetLocationCount(tp, LOCATION_SZONE) > 0
    end
    Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_EQUIP)
    Duel.SelectTarget(tp, s.tgfilter, tp, 0, LOCATION_MZONE, 1, 1, nil)
    Duel.SetOperationInfo(0, CATEGORY_EQUIP, nil, 1, tp, LOCATION_DECK)
    -- Solo declarar la operación de Special Summon si la condición se cumple
    if s.allwinddark(tp) then
        Duel.SetOperationInfo(0, CATEGORY_SPECIAL_SUMMON, nil, 1, tp, LOCATION_EXTRA)
    end
end

-- ============================================
-- OPERACIÓN
-- ============================================
function s.activate(e, tp, eg, ep, ev, re, r, rp)
    local c = e:GetHandler()
    local tc = Duel.GetFirstTarget()
    if not tc or not tc:IsRelateToEffect(e) or tc:IsFacedown() then return end
    if Duel.GetLocationCount(tp, LOCATION_SZONE) <= 0 then return end

    -- === PASO 1: Equipar Goresacred Touch del Deck al monstruo del oponente ===
    Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_EQUIP)
    local g = Duel.SelectMatchingCard(tp, s.eqfilter, tp, LOCATION_DECK, 0, 1, 1, nil)
    local ec = g:GetFirst()
    if not ec then return end

    if not Duel.Equip(tp, ec, tc, true) then return end

    -- Registrar el límite de equipamiento
    local e1 = Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_EQUIP_LIMIT)
    e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
    e1:SetValue(function(e, ec) return ec == e:GetLabelObject() end)
    e1:SetReset(RESET_EVENT + RESETS_STANDARD)
    e1:SetLabelObject(tc)
    ec:RegisterEffect(e1)

    -- === PASO 2: Comprobar la condición DARK/WIND ===
    if not s.allwinddark(tp) then return end

    -- === PASO 3: Efecto opcional: Invocar Synchro Goresacred ===
    if not Duel.IsExistingMatchingCard(function(sc) return s.syfilter(sc, e, tp) end,
        tp, LOCATION_EXTRA, 0, 1, nil) then
        return
    end
    if not Duel.SelectYesNo(tp, aux.Stringid(id, 1)) then return end

    Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_SPSUMMON)
    local sg = Duel.SelectMatchingCard(tp, function(sc) return s.syfilter(sc, e, tp) end,
        tp, LOCATION_EXTRA, 0, 1, 1, nil)
    local sc = sg:GetFirst()
    if not sc then return end

    -- Invocar ignorando condiciones
    Duel.BreakEffect()
    if Duel.SpecialSummon(sc, 0, tp, tp, true, true, POS_FACEUP) == 0 then return end

    -- === PASO 4: Registrar el retorno al Extra Deck durante la End Phase ===
    local e2 = Effect.CreateEffect(c)
    e2:SetType(EFFECT_TYPE_FIELD + EFFECT_TYPE_CONTINUOUS)
    e2:SetCode(EVENT_PHASE + PHASE_END)
    e2:SetCountLimit(1)
    e2:SetRange(LOCATION_MZONE)
    e2:SetOperation(s.retop)
    e2:SetReset(RESET_EVENT + RESETS_STANDARD + RESET_PHASE + PHASE_END)
    sc:RegisterEffect(e2)
end

-- ============================================
-- Retorno al Extra Deck durante la End Phase
-- ============================================
function s.retop(e, tp, eg, ep, ev, re, r, rp)
    local c = e:GetHandler()
    Duel.SendtoDeck(c, nil, SEQ_DECKTOP, REASON_EFFECT)
end