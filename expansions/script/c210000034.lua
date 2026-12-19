-- Goresacred Touched
-- ID: 210000034
local s,id=GetID()
local SET_GORESACRED = 0xDAF4
local CARD_GORESACRED_TOUCH = 210000033

function s.initial_effect(c)
    -- ============================================
    -- Procedimiento de Invocación por Sincronía
    -- Materiales: "Goresacred Touch" + 1 Monstruo de Efecto no-Tuner
    -- ============================================
    c:EnableReviveLimit()
    Synchro.AddProcedure(c,
        aux.FilterBoolFunction(Card.IsCode, CARD_GORESACRED_TOUCH), 1, 1, -- Tuner: Goresacred Touch
        Synchro.NonTuner(function(tc) return tc:IsType(TYPE_EFFECT) end), 1, 1 -- No-Tuner: Effect Monster
    )

    -- ============================================
    -- Efecto 1: Invocación Especial desde el Deck Extra
    -- enviando al GY un monstruo equipado con una carta "Goresacred"
    -- ============================================
    local e1 = Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_SPSUMMON_PROC)
    e1:SetProperty(EFFECT_FLAG_UNCOPYABLE + EFFECT_FLAG_SPSUM_PARAM)
    e1:SetRange(LOCATION_EXTRA)
    e1:SetTargetRange(POS_FACEUP_ATTACK, 0)
    e1:SetCondition(s.spcon)
    e1:SetTarget(s.sptg)
    e1:SetOperation(s.spop)
    e1:SetValue(SUMMON_TYPE_SYNCHRO)
    c:RegisterEffect(e1)

    -- ============================================
    -- Efecto 2: Al ser Invocada desde el Deck Extra, añadir 1 Mágica/Trampa "Goresacred"
    -- ============================================
    local e2 = Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id, 0))
    e2:SetCategory(CATEGORY_TOHAND + CATEGORY_SEARCH)
    e2:SetType(EFFECT_TYPE_SINGLE + EFFECT_TYPE_TRIGGER_O)
    e2:SetCode(EVENT_SPSUMMON_SUCCESS)
    e2:SetProperty(EFFECT_FLAG_DELAY)
    e2:SetCountLimit(1, id)
    e2:SetTarget(s.thtg)
    e2:SetOperation(s.thop)
    c:RegisterEffect(e2)

    -- ============================================
    -- Efecto 3: Equiparse desde mano o GY a un "Goresacred" que controles
    -- ============================================
    local e3 = Effect.CreateEffect(c)
    e3:SetDescription(aux.Stringid(id, 1))
    e3:SetCategory(CATEGORY_EQUIP)
    e3:SetType(EFFECT_TYPE_QUICK_O)
    e3:SetCode(EVENT_FREE_CHAIN)
    e3:SetRange(LOCATION_HAND + LOCATION_GRAVE)
    e3:SetProperty(EFFECT_FLAG_CARD_TARGET)
    e3:SetCountLimit(1, id + 1)
    e3:SetTarget(s.eqtg)
    e3:SetOperation(s.eqop)
    c:RegisterEffect(e3)
end

-- ============================================
-- EFECTO 1: Invocación Especial alternativa
-- ============================================

-- Filtro: monstruo boca arriba que esté equipado con una carta "Goresacred"
function s.spfilter(c)
    if not c:IsFaceup() or not c:IsMonster() then return false end
    if not c:IsAbleToGraveAsCost() then return false end
    local eq = c:GetEquipGroup()
    if not eq or eq:GetCount() == 0 then return false end
    return eq:IsExists(function(ec)
        return ec:IsSetCard(SET_GORESACRED)
    end, 1, nil)
end

function s.spcon(e, c)
    if c == nil then return true end
    local tp = c:GetControler()
    return Duel.GetLocationCount(tp, LOCATION_MZONE) > 0
        and Duel.IsExistingMatchingCard(s.spfilter, tp, LOCATION_MZONE, LOCATION_MZONE, 1, nil)
end

function s.sptg(e, tp, eg, ep, ev, re, r, rp, chk, c)
    local g = Duel.GetMatchingGroup(s.spfilter, tp, LOCATION_MZONE, LOCATION_MZONE, nil)
    if chk == 0 then return #g > 0 end
    Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_TOGRAVE)
    local sg = g:Select(tp, 1, 1, nil)
    if #sg > 0 then
        sg:KeepAlive()
        e:SetLabelObject(sg)
        return true
    end
    return false
end

function s.spop(e, tp, eg, ep, ev, re, r, rp, c)
    local g = e:GetLabelObject()
    if not g then return end
    Duel.SendtoGrave(g, REASON_COST + REASON_MATERIAL + REASON_SYNCHRO)
    g:DeleteGroup()
end

-- ============================================
-- EFECTO 2: Añadir 1 Mágica/Trampa "Goresacred" del Deck
-- ============================================

function s.thfilter(c)
    return c:IsSetCard(SET_GORESACRED)
        and (c:IsType(TYPE_SPELL) or c:IsType(TYPE_TRAP))
        and c:IsAbleToHand()
end

function s.thtg(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then
        return Duel.IsExistingMatchingCard(s.thfilter, tp, LOCATION_DECK, 0, 1, nil)
    end
    Duel.SetOperationInfo(0, CATEGORY_TOHAND, nil, 1, tp, LOCATION_DECK)
end

function s.thop(e, tp, eg, ep, ev, re, r, rp)
    Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_ATOHAND)
    local g = Duel.SelectMatchingCard(tp, s.thfilter, tp, LOCATION_DECK, 0, 1, 1, nil)
    if #g > 0 then
        Duel.SendtoHand(g, nil, REASON_EFFECT)
        Duel.ConfirmCards(1 - tp, g)
    end
end

-- ============================================
-- EFECTO 3: Equiparse desde mano o GY a un "Goresacred"
-- ============================================

function s.eqfilter(c)
    return c:IsFaceup() and c:IsMonster() and c:IsSetCard(SET_GORESACRED)
end

function s.eqtg(e, tp, eg, ep, ev, re, r, rp, chk, chkc)
    local c = e:GetHandler()
    if chkc then
        return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.eqfilter(chkc)
    end
    if chk == 0 then
        return Duel.GetLocationCount(tp, LOCATION_SZONE) > 0
            and Duel.IsExistingTarget(s.eqfilter, tp, LOCATION_MZONE, 0, 1, nil)
    end
    Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_EQUIP)
    Duel.SelectTarget(tp, s.eqfilter, tp, LOCATION_MZONE, 0, 1, 1, nil)
    Duel.SetOperationInfo(0, CATEGORY_EQUIP, c, 1, 0, 0)
end

function s.eqop(e, tp, eg, ep, ev, re, r, rp)
    local c = e:GetHandler()
    local tc = Duel.GetFirstTarget()
    if not c:IsRelateToEffect(e) then return end
    if not tc or not tc:IsRelateToEffect(e) or tc:IsFacedown() then return end
    if Duel.GetLocationCount(tp, LOCATION_SZONE) <= 0 then return end
    if Duel.Equip(tp, c, tc, true) then
        -- Registrar el límite de equipamiento
        local e1 = Effect.CreateEffect(c)
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_EQUIP_LIMIT)
        e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
        e1:SetValue(function(e, ec) return ec == e:GetLabelObject() end)
        e1:SetReset(RESET_EVENT + RESETS_STANDARD)
        e1:SetLabelObject(tc)
        c:RegisterEffect(e1)

        -- Otorgar al monstruo equipado el efecto de descarte
        local e2 = Effect.CreateEffect(c)
        e2:SetType(EFFECT_TYPE_FIELD)
        e2:SetCode(EFFECT_ACTIVATE_COST)
        e2:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
        e2:SetTargetRange(0, 1) -- afecta al oponente
        e2:SetCondition(s.actcon)
        e2:SetTarget(s.actfilter)
        e2:SetCost(s.actcost)
        e2:SetReset(RESET_EVENT + RESETS_STANDARD)
        c:RegisterEffect(e2)
    end
end

-- La restricción solo está activa mientras la carta esté equipada
function s.actcon(e)
    local c = e:GetHandler()
    return c:IsLocation(LOCATION_SZONE) and c:GetEquipTarget() ~= nil
end

-- Filtrar: solo efectos de monstruos del oponente
function s.actfilter(e, te)
    if not te then return false end
    if not te:IsActiveType(TYPE_MONSTER) then return false end
    local h = te:GetHandler()
    if not h then return false end
    -- Solo los efectos del oponente
    return h:IsControler(1 - e:GetHandlerPlayer())
end

-- Coste: el oponente debe descartar 1 carta de su mano
function s.actcost(e, tp, eg, ep, ev, re, r, rp, c)
    -- Si el oponente no tiene cartas, no puede activar efectos de monstruos
    if Duel.GetFieldGroupCount(1 - tp, LOCATION_HAND, 0) == 0 then
        return false
    end
    Duel.DiscardHand(1 - tp, nil, 1, 1, REASON_COST)
    return true
end