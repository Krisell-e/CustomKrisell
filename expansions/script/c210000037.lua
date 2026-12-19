-- Skytopia, The Flying City
-- ID: 210000037
local s,id=GetID()
local SET_WINDSEARCHER = 0xDAF2
local SET_WINDSACRED = 0xDAF3

function s.initial_effect(c)
    -- ============================================
    -- Efecto de activación (sin condiciones, siempre activable desde la mano)
    -- ============================================
    local e_act = Effect.CreateEffect(c)
    e_act:SetType(EFFECT_TYPE_ACTIVATE)
    e_act:SetCode(EVENT_FREE_CHAIN)
    c:RegisterEffect(e_act)

    -- ============================================
    -- Efecto 1: Protección contra destrucción por efecto
    -- ============================================
    local e1 = Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD + EFFECT_TYPE_CONTINUOUS)
    e1:SetCode(EVENT_CHAIN_SOLVING)
    e1:SetRange(LOCATION_FZONE)
    e1:SetCondition(s.descon)
    e1:SetOperation(s.desop)
    c:RegisterEffect(e1)

    -- ============================================
    -- Efecto 2: Efectos modales (una vez por turno)
    -- Solo activable si hay al menos 1 modo posible
    -- ============================================
    local e2 = Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id, 0))
    e2:SetType(EFFECT_TYPE_IGNITION)
    e2:SetRange(LOCATION_FZONE)
    e2:SetCountLimit(1)
    e2:SetTarget(s.mttg)
    e2:SetOperation(s.mtop)
    c:RegisterEffect(e2)
end

-- ============================================
-- FUNCIÓN AUXILIAR: Comprobar si hay modos posibles
-- ============================================
function s.has_modes(e, tp)
    local b1 = Duel.IsExistingMatchingCard(s.thfilter, tp, LOCATION_GRAVE, 0, 2, nil)
    local b2 = Duel.GetLocationCount(tp, LOCATION_MZONE) > 0
        and Duel.IsExistingMatchingCard(s.spfilter, tp, LOCATION_GRAVE, 0, 1, nil, e, tp)
    return b1, b2
end

-- ============================================
-- EFECTO 1: Protección contra destrucción por efecto
-- ============================================
function s.descon(e, tp, eg, ep, ev, re, r, rp)
    if not re then return false end
    local cat = re:GetCategory()
    if not cat then return false end
    if (cat & CATEGORY_DESTROY) == 0 then return false end
    return true
end

function s.desop(e, tp, eg, ep, ev, re, r, rp)
    local c = e:GetHandler()
    if e:GetLabel() == Duel.GetTurnCount() then return end

    local targets = re:GetTarget()
    if not targets then return end
    local dg = targets:Clone()
    dg:KeepAlive()

    local g = dg:Filter(function(tc)
        return tc:IsFaceup()
            and tc:IsType(TYPE_SYNCHRO)
            and tc:IsAttribute(ATTRIBUTE_WIND)
            and tc:IsControler(tp)
    end, nil)

    if #g > 0 then
        for tc in aux.Next(g) do
            local e_prot = Effect.CreateEffect(c)
            e_prot:SetType(EFFECT_TYPE_SINGLE)
            e_prot:SetCode(EFFECT_INDESTRUCTABLE_EFFECT)
            e_prot:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
            e_prot:SetValue(1)
            e_prot:SetReset(RESET_CHAIN)
            tc:RegisterEffect(e_prot)
        end
        e:SetLabel(Duel.GetTurnCount())
    end

    dg:DeleteGroup()
end

-- ============================================
-- EFECTO 2: Efectos modales
-- ============================================
function s.thfilter(c)
    return (c:IsSetCard(SET_WINDSEARCHER) or c:IsSetCard(SET_WINDSACRED))
        and c:IsAbleToHand()
end

function s.spfilter(c, e, tp)
    return c:IsType(TYPE_SYNCHRO)
        and c:IsAttribute(ATTRIBUTE_WIND)
        and c:IsCanBeSpecialSummoned(e, 0, tp, false, false)
end

function s.mttg(e, tp, eg, ep, ev, re, r, rp, chk)
    -- *** Solo se puede activar el efecto si hay al menos 1 modo posible ***
    if chk == 0 then
        local b1, b2 = s.has_modes(e, tp)
        return b1 or b2
    end

    local b1, b2 = s.has_modes(e, tp)

    -- Elegir modo (si solo uno es posible, se selecciona automáticamente)
    local op
    if b1 and b2 then
        op = Duel.SelectOption(tp, aux.Stringid(id, 1), aux.Stringid(id, 2))
    elseif b1 then
        op = 0
    else
        op = 1
    end
    e:SetLabel(op)

    if op == 0 then
        Duel.SetOperationInfo(0, CATEGORY_TOHAND, nil, 2, tp, LOCATION_GRAVE)
    else
        Duel.SetOperationInfo(0, CATEGORY_SPECIAL_SUMMON, nil, 1, tp, LOCATION_GRAVE)
    end
end

function s.mtop(e, tp, eg, ep, ev, re, r, rp)
    local op = e:GetLabel()

    if op == 0 then
        Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_ATOHAND)
        local g = Duel.SelectMatchingCard(tp, s.thfilter, tp, LOCATION_GRAVE, 0, 2, 2, nil)
        if #g > 0 then
            Duel.SendtoHand(g, nil, REASON_EFFECT)
            Duel.ConfirmCards(1 - tp, g)
        end
    elseif op == 1 then
        if Duel.GetLocationCount(tp, LOCATION_MZONE) <= 0 then return end
        Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_SPSUMMON)
        local g = Duel.SelectMatchingCard(tp, s.spfilter, tp, LOCATION_GRAVE, 0, 1, 1, nil, e, tp)
        local tc = g:GetFirst()
        if tc then
            Duel.SpecialSummon(tc, 0, tp, tp, false, false, POS_FACEUP)
        end
    end
end