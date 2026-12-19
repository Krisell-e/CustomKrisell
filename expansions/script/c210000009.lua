--Swampnemic Fagositosis
--Trampa Normal
local s,id=GetID()

function s.initial_effect(c)
    --[[ Efecto 1: Selecciona 1 Monstruo de Fusión Aqua que controles;
         equípale hasta 2 monstruos del Campo o Cementerio de tu oponente.
         (Solo puedes usar este efecto de "Swampnemic Fagositosis" una vez por turno.) ]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_EQUIP)
    e1:SetType(EFFECT_TYPE_ACTIVATE)
    e1:SetCode(EVENT_FREE_CHAIN)
    e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
    e1:SetCountLimit(1,{id,0})
    e1:SetTarget(s.eqtg)
    e1:SetOperation(s.eqop)
    c:RegisterEffect(e1)

    --[[ Efecto 2: Puedes desterrar esta carta en tu Cementerio;
         selecciona 2 monstruos Aqua en tu Cementerio y 1 Monstruo de Fusión Aqua que controles,
         y equípalos a ese objetivo.
         (Solo puedes usar este efecto de "Swampnemic Fagositosis" una vez por turno.) ]]
    local e2=Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id,1))
    e2:SetCategory(CATEGORY_EQUIP)
    e2:SetType(EFFECT_TYPE_QUICK_O)
    e2:SetCode(EVENT_FREE_CHAIN)
    e2:SetRange(LOCATION_GRAVE)
    e2:SetCountLimit(1,{id,1})
    e2:SetCost(s.eqcost2)
    e2:SetTarget(s.eqtg2)
    e2:SetOperation(s.eqop2)
    c:RegisterEffect(e2)
end

-- ============================================
-- FILTROS COMPARTIDOS
-- ============================================
function s.tgfilter(c,tp)
    return c:IsFaceup() and c:IsRace(RACE_AQUA) and c:IsType(TYPE_FUSION) and c:IsControler(tp)
end

-- Efecto de límite de equipamiento (evita que el equipo se destruya)
function s.eqlimit(e,c)
    return e:GetOwner()==c
end

-- ============================================
-- EFECTO 1: Equipar hasta 2 monstruos del oponente desde campo/GY
-- ============================================

-- Filter: monstruos del oponente en campo (boca arriba) o GY
function s.eqfilter(c)
    return c:IsType(TYPE_MONSTER) and (not c:IsLocation(LOCATION_MZONE) or c:IsFaceup())
end

-- Target
function s.eqtg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
    if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.tgfilter(chkc,tp) end
    if chk==0 then
        return Duel.IsExistingTarget(s.tgfilter,tp,LOCATION_MZONE,0,1,nil,tp)
            and Duel.IsExistingMatchingCard(s.eqfilter,1-tp,LOCATION_MZONE+LOCATION_GRAVE,0,1,nil)
    end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
    Duel.SelectTarget(tp,s.tgfilter,tp,LOCATION_MZONE,0,1,1,nil,tp)
    Duel.SetOperationInfo(0,CATEGORY_EQUIP,nil,1,1-tp,LOCATION_MZONE+LOCATION_GRAVE)
end

-- Operation
function s.eqop(e,tp,eg,ep,ev,re,r,rp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsRelateToEffect(e) or tc:IsFacedown() then return end

    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
    local g=Duel.SelectMatchingCard(tp,s.eqfilter,1-tp,LOCATION_MZONE+LOCATION_GRAVE,0,1,2,nil)
    if #g>0 then
        local eqc=g:GetFirst()
        while eqc do
            if not eqc:IsImmuneToEffect(e) then
                Duel.Equip(tp,eqc,tc,true)
                -- Registrar efecto de equipamiento para que no se destruya
                local e1=Effect.CreateEffect(tc)
                e1:SetType(EFFECT_TYPE_SINGLE)
                e1:SetCode(EFFECT_EQUIP_LIMIT)
                e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
                e1:SetValue(s.eqlimit)
                e1:SetReset(RESET_EVENT+RESETS_STANDARD)
                eqc:RegisterEffect(e1)
            end
            eqc=g:GetNext()
        end
    end
end

-- ============================================
-- EFECTO 2: Banish desde GY → Equipar 2 Aqua de tu GY a un Aqua Fusion
-- ============================================

-- Costo: desterrar esta carta del Cementerio
function s.eqcost2(e,tp,eg,ep,ev,re,r,rp,chk)
    local c=e:GetHandler()
    if chk==0 then return c:IsAbleToRemoveAsCost() end
    Duel.Remove(c,POS_FACEUP,REASON_COST)
end

-- Filter: Aqua en tu Cementerio
function s.eqfilter2(c)
    return c:IsRace(RACE_AQUA) and c:IsType(TYPE_MONSTER)
end

-- Target
function s.eqtg2(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
    if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.tgfilter(chkc,tp) end
    if chk==0 then
        return Duel.IsExistingTarget(s.tgfilter,tp,LOCATION_MZONE,0,1,nil,tp)
            and Duel.IsExistingMatchingCard(s.eqfilter2,tp,LOCATION_GRAVE,0,2,nil)
    end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
    Duel.SelectTarget(tp,s.tgfilter,tp,LOCATION_MZONE,0,1,1,nil,tp)
    Duel.SetOperationInfo(0,CATEGORY_EQUIP,nil,2,tp,LOCATION_GRAVE)
end

-- Operation
function s.eqop2(e,tp,eg,ep,ev,re,r,rp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsRelateToEffect(e) or tc:IsFacedown() then return end

    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
    local g=Duel.SelectMatchingCard(tp,s.eqfilter2,tp,LOCATION_GRAVE,0,2,2,nil)
    if #g==2 then
        local eqc=g:GetFirst()
        while eqc do
            if not eqc:IsImmuneToEffect(e) then
                Duel.Equip(tp,eqc,tc)
                -- Registrar efecto de equipamiento para que no se destruya
                local e1=Effect.CreateEffect(tc)
                e1:SetType(EFFECT_TYPE_SINGLE)
                e1:SetCode(EFFECT_EQUIP_LIMIT)
                e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
                e1:SetValue(s.eqlimit)
                e1:SetReset(RESET_EVENT+RESETS_STANDARD)
                eqc:RegisterEffect(e1)
            end
            eqc=g:GetNext()
        end
    end
end
