--Adipocyte Swampnemic
--Scripted for EDOPro
local id=210000016

function c210000016.initial_effect(c)
    --[[Effect 1: If you control a Level 3 or lower Aqua monster while this card is in your hand or GY:
    You can Special Summon this card.--]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
    e1:SetType(EFFECT_TYPE_IGNITION)
    e1:SetRange(LOCATION_HAND+LOCATION_GRAVE)
    e1:SetCountLimit(1,id)
    e1:SetCondition(spscon)
    e1:SetTarget(spstg)
    e1:SetOperation(spsop)
    c:RegisterEffect(e1)
    
    --[[Effect 2: If this card is used as Fusion Material for a Fusion Summon of a "Swampnemic" monster:
    You can target 1 Level 3 or lower Aqua monster in your GY; add it to your hand.--]]
    local e2=Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id,1))
    e2:SetCategory(CATEGORY_TOHAND)
    e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
    e2:SetCode(EVENT_BE_MATERIAL)
    e2:SetProperty(EFFECT_FLAG_DELAY+EFFECT_FLAG_CARD_TARGET)
    e2:SetCountLimit(1,id+1)
    e2:SetCondition(thcon)
    e2:SetTarget(thtg)
    e2:SetOperation(thop)
    c:RegisterEffect(e2)
end

-- Effect 1: Condition - control a Level 3 or lower AQUA monster
function spscon(e,tp,eg,ep,ev,re,r,rp)
    return Duel.IsExistingMatchingCard(spsfilter,tp,LOCATION_MZONE,0,1,nil)
end

function spsfilter(c)
    return c:IsFaceup() and c:IsRace(RACE_AQUA) and c:IsLevelBelow(3)
end

-- Effect 1: Target
function spstg(e,tp,eg,ep,ev,re,r,rp,chk)
    local c=e:GetHandler()
    if chk==0 then
        return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
            and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
    end
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,c,1,0,0)
end

-- Effect 1: Operation
function spsop(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    if c:IsRelateToEffect(e) then
        Duel.SpecialSummon(c,0,tp,tp,false,false,POS_FACEUP)
    end
end

-- Effect 2: Condition - used as Fusion Material for a "Swampnemic" monster
function thcon(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    local rc=c:GetReasonCard()
    return r==REASON_FUSION and rc and rc:IsSetCard(0x1389)
end

-- Effect 2: Filter for target
function thfilter(c)
    return c:IsRace(RACE_AQUA) and c:IsLevelBelow(3) and c:IsAbleToHand()
end

-- Effect 2: Target
function thtg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
    if chkc then return chkc:IsLocation(LOCATION_GRAVE) and chkc:IsControler(tp) and thfilter(chkc) end
    if chk==0 then return Duel.IsExistingTarget(thfilter,tp,LOCATION_GRAVE,0,1,nil) end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
    local g=Duel.SelectTarget(tp,thfilter,tp,LOCATION_GRAVE,0,1,1,nil)
    Duel.SetOperationInfo(0,CATEGORY_TOHAND,g,1,0,0)
end

-- Effect 2: Operation
function thop(e,tp,eg,ep,ev,re,r,rp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
        Duel.SendtoHand(tc,nil,REASON_EFFECT)
        Duel.ConfirmCards(1-tp,tc)
    end
end