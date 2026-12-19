--Macrophage Swampnemic
--Scripted for EDOPro
local s,id=GetID()

function s.initial_effect(c)
    --Xyz Summon
    c:EnableReviveLimit()
    Xyz.AddProcedure(c,aux.FilterBoolFunctionEx(Card.IsRace,RACE_AQUA),3,2,nil,nil,Xyz.InfiniteMats)

    --[[ Efecto 1: Esta carta es tratada como un Monstruo de Fusión
         mientras esté boca arriba en el Campo o en el Cementerio. ]]
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_ADD_TYPE)
    e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
    e1:SetRange(LOCATION_MZONE+LOCATION_GRAVE)
    e1:SetValue(TYPE_FUSION)
    c:RegisterEffect(e1)

    --[[ Efecto 2: Esta carta gana 1000 ATK por cada material acoplado. ]]
    local e2=Effect.CreateEffect(c)
    e2:SetType(EFFECT_TYPE_SINGLE)
    e2:SetCode(EFFECT_UPDATE_ATTACK)
    e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
    e2:SetRange(LOCATION_MZONE)
    e2:SetValue(s.atkval)
    c:RegisterEffect(e2)

    --[[ Efecto 3: Una vez por turno, puedes desacoplar 1 material;
         añade 1 carta "Swampnemic" desde tu Deck o Cementerio a tu mano. ]]
    local e3=Effect.CreateEffect(c)
    e3:SetDescription(aux.Stringid(id,0))
    e3:SetCategory(CATEGORY_TOHAND+CATEGORY_SEARCH)
    e3:SetType(EFFECT_TYPE_IGNITION)
    e3:SetRange(LOCATION_MZONE)
    e3:SetCountLimit(1,id+1)  -- <-- CORREGIDO: añadido límite una vez por turno
    e3:SetCost(s.thcost)
    e3:SetTarget(s.thtg)
    e3:SetOperation(s.thop)
    c:RegisterEffect(e3)

    --[[ Efecto 4: Cuando un monstruo Aqua es Invocado a tu Campo:
         puedes acoplar 1 monstruo que controle tu oponente a esta carta como material.
         (Solo puedes usar este efecto de "Macrophage Swampnemic" una vez por turno.) ]]
    local e4=Effect.CreateEffect(c)
    e4:SetDescription(aux.Stringid(id,1))
    e4:SetType(EFFECT_TYPE_TRIGGER_O+EFFECT_TYPE_FIELD)
    e4:SetProperty(EFFECT_FLAG_DELAY)
    e4:SetCode(EVENT_SUMMON_SUCCESS)
    e4:SetRange(LOCATION_MZONE)
    e4:SetCountLimit(1,id)
    e4:SetCondition(s.atcon)
    e4:SetTarget(s.attg)
    e4:SetOperation(s.atop)
    c:RegisterEffect(e4)

    local e5=e4:Clone()
    e5:SetCode(EVENT_SPSUMMON_SUCCESS)
    c:RegisterEffect(e5)
end

-- ============================================
-- EFECTO 2: Ganar 1000 ATK por cada material
-- ============================================
-- FIX: Antes sumaba el ATK base de cada material (GetBaseAttack).
-- Ahora cuenta materiales y multiplica por 1000, independientemente del monstruo.
function s.atkval(e,c)
    return c:GetOverlayCount()*1000
end

-- ============================================
-- EFECTO 3: Desacoplar → Añadir Swampnemic desde Deck o GY
-- ============================================

-- Costo: desacoplar 1 material
function s.thcost(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return e:GetHandler():CheckRemoveOverlayCard(tp,1,REASON_COST) end
    e:GetHandler():RemoveOverlayCard(tp,1,1,REASON_COST)
end

-- Filter: carta Swampnemic que se pueda añadir a la mano
function s.thfilter(c)
    return c:IsSetCard(0x1389) and c:IsAbleToHand()
end

-- Target
function s.thtg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.IsExistingMatchingCard(s.thfilter,tp,LOCATION_DECK+LOCATION_GRAVE,0,1,nil)
    end
    Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK+LOCATION_GRAVE)
end

-- Operation
function s.thop(e,tp,eg,ep,ev,re,r,rp)
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
    local g=Duel.SelectMatchingCard(tp,aux.NecroValleyFilter(s.thfilter),tp,LOCATION_DECK+LOCATION_GRAVE,0,1,1,nil)
    if #g>0 then
        Duel.SendtoHand(g,nil,REASON_EFFECT)
        Duel.ConfirmCards(1-tp,g)
    end
end

-- ============================================
-- EFECTO 4: Acoplar monstruo del oponente cuando un Aqua es invocado
-- ============================================

-- Condition: en el grupo de invocados hay al menos 1 monstruo Aqua en tu Campo
function s.atcon(e,tp,eg,ep,ev,re,r,rp)
    return eg:IsExists(s.cfilter,1,nil,tp)
end

function s.cfilter(c,tp)
    return c:IsRace(RACE_AQUA) and c:IsControler(tp) and c:IsLocation(LOCATION_MZONE)
end

-- Target: verifica que el oponente tenga al menos 1 monstruo
function s.attg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.IsExistingMatchingCard(Card.IsFaceup,tp,0,LOCATION_MZONE,1,nil)
    end
end

-- Operation: selecciona y acopla 1 monstruo del oponente
function s.atop(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    if not c:IsRelateToEffect(e) then return end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_XMATERIAL)
    local g=Duel.SelectMatchingCard(tp,Card.IsFaceup,tp,0,LOCATION_MZONE,1,1,nil)
    local tc=g:GetFirst()
    if tc then
        Duel.Overlay(c,tc)
    end
end