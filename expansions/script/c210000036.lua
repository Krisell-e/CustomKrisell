-- Windsearcher Expedition
-- ID: 210000036
local s,id=GetID()
local SET_WINDSEARCHER = 0xDAF2
local SET_WINDSACRED = 0xDAF3

function s.initial_effect(c)
    -- Activar: efecto modal (añadir Windsearcher O equipar Windsacred)
    local e1 = Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id, 0))
    e1:SetCategory(CATEGORY_TOHAND + CATEGORY_SEARCH + CATEGORY_EQUIP)
    e1:SetType(EFFECT_TYPE_ACTIVATE)
    e1:SetCode(EVENT_FREE_CHAIN)
    e1:SetCountLimit(1, id)
    e1:SetTarget(s.target)
    e1:SetOperation(s.activate)
    c:RegisterEffect(e1)
end

-- ============================================
-- Filtros
-- ============================================

-- Filtro: monstruo "Windsearcher" en el Deck para añadir a la mano
function s.thfilter(c)
    return c:IsSetCard(SET_WINDSEARCHER) and c:IsMonster() and c:IsAbleToHand()
end

-- Filtro: monstruo "Windsacred" en el Deck para equipar
function s.eqfilter(c)
    return c:IsSetCard(SET_WINDSACRED) and c:IsMonster()
        and c:IsAbleToChangeControler()
        and not c:IsForbidden()
end

-- Filtro: monstruo "Windsearcher" que controlas
function s.monfilter(c)
    return c:IsFaceup() and c:IsSetCard(SET_WINDSEARCHER)
end

-- ============================================
-- TARGET: Elegir uno de los dos modos
-- ============================================
function s.target(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then
        local b1 = Duel.IsExistingMatchingCard(s.thfilter, tp, LOCATION_DECK, 0, 1, nil)
        local b2 = Duel.IsExistingMatchingCard(s.eqfilter, tp, LOCATION_DECK, 0, 1, nil)
            and Duel.IsExistingMatchingCard(s.monfilter, tp, LOCATION_MZONE, 0, 1, nil)
            and Duel.GetLocationCount(tp, LOCATION_SZONE) > 0
        return b1 or b2
    end

    local b1 = Duel.IsExistingMatchingCard(s.thfilter, tp, LOCATION_DECK, 0, 1, nil)
    local b2 = Duel.IsExistingMatchingCard(s.eqfilter, tp, LOCATION_DECK, 0, 1, nil)
        and Duel.IsExistingMatchingCard(s.monfilter, tp, LOCATION_MZONE, 0, 1, nil)
        and Duel.GetLocationCount(tp, LOCATION_SZONE) > 0

    -- Elegir el modo (si solo uno es posible, se selecciona automáticamente)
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
        Duel.SetOperationInfo(0, CATEGORY_TOHAND, nil, 1, tp, LOCATION_DECK)
    else
        Duel.SetOperationInfo(0, CATEGORY_EQUIP, nil, 1, tp, LOCATION_DECK)
    end
end

-- ============================================
-- OPERACIÓN: Ejecutar el modo elegido
-- ============================================
function s.activate(e, tp, eg, ep, ev, re, r, rp)
    local op = e:GetLabel()

    if op == 0 then
        -- ===== Modo 1: Añadir 1 monstruo Windsearcher del Deck =====
        Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_ATOHAND)
        local g = Duel.SelectMatchingCard(tp, s.thfilter, tp, LOCATION_DECK, 0, 1, 1, nil)
        if #g > 0 then
            Duel.SendtoHand(g, nil, REASON_EFFECT)
            Duel.ConfirmCards(1 - tp, g)
        end
    else
        -- ===== Modo 2: Equipar 1 Windsacred del Deck a un Windsearcher =====
        if Duel.GetLocationCount(tp, LOCATION_SZONE) <= 0 then return end

        -- Seleccionar el monstruo objetivo (Windsearcher que controlas)
        Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_EQUIP)
        local tc = Duel.SelectMatchingCard(tp, s.monfilter, tp, LOCATION_MZONE, 0, 1, 1, nil):GetFirst()
        if not tc then return end

        -- Seleccionar el Windsacred a equipar desde el Deck
        Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_EQUIP)
        local g = Duel.SelectMatchingCard(tp, s.eqfilter, tp, LOCATION_DECK, 0, 1, 1, nil)
        local ec = g:GetFirst()
        if not ec then return end

        s.doequip(e, tp, ec, tc)
    end
end

-- ============================================
-- FUNCIÓN AUXILIAR: Equipar como Mágica de Equipo
-- ============================================
function s.doequip(e, tp, ec, target)
    local c = e:GetHandler()
    if not Duel.Equip(tp, ec, target, true) then return end

    -- Registrar el límite de equipamiento para que solo aplique a ese objetivo
    local e1 = Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_EQUIP_LIMIT)
    e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
    e1:SetValue(function(e, ec) return ec == e:GetLabelObject() end)
    e1:SetReset(RESET_EVENT + RESETS_STANDARD)
    e1:SetLabelObject(target)
    ec:RegisterEffect(e1)
end